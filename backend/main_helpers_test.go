package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// Эти тесты не требуют PostgreSQL: хендлеры отклоняют запрос до обращения к БД.

func TestHealthHandlers(t *testing.T) {
	for _, path := range []string{"/health", "/api/health"} {
		w := call(health, http.MethodGet, path, "", "")
		if w.Code != http.StatusOK || w.Body.String() != "OK" {
			t.Errorf("%s = %d %q, want 200 OK", path, w.Code, w.Body.String())
		}
	}
}

func TestNormalizeTitleValidation(t *testing.T) {
	tests := []struct {
		name  string
		input string
		want  string
		ok    bool
	}{
		{name: "ordinary", input: "  Купить молоко  ", want: "Купить молоко", ok: true},
		{name: "blank", input: "   ", want: "", ok: false},
		{name: "empty", input: "", want: "", ok: false},
		{name: "too long", input: strings.Repeat("x", maxTitleLen+1), want: "", ok: false},
		{name: "unicode limit", input: strings.Repeat("ы", maxTitleLen), want: strings.Repeat("ы", maxTitleLen), ok: true},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, ok := normalizeTitle(tt.input)
			if ok != tt.ok || got != tt.want {
				t.Errorf("normalizeTitle() = (%q, %v), want (%q, %v)", got, ok, tt.want, tt.ok)
			}
		})
	}
}

func TestCreateRejectsOversizedBody(t *testing.T) {
	body := `{"title":"` + strings.Repeat("a", maxBodyBytes) + `"}`
	w := call(createTask, http.MethodPost, "/api/tasks", "", body)
	if w.Code != http.StatusRequestEntityTooLarge {
		t.Errorf("oversized body = %d, want 413", w.Code)
	}
}

func TestCreateRejectsTrailingJSON(t *testing.T) {
	w := call(createTask, http.MethodPost, "/api/tasks", "", `{"title":"первая"} {"title":"вторая"}`)
	if w.Code != http.StatusBadRequest {
		t.Errorf("trailing JSON = %d, want 400", w.Code)
	}
}

func TestUpdateRejectsInvalidID(t *testing.T) {
	w := call(updateTask, http.MethodPut, "/api/tasks/not-a-number", "not-a-number", `{"completed":true}`)
	if w.Code != http.StatusBadRequest {
		t.Errorf("invalid id = %d, want 400", w.Code)
	}
}

func TestParseOrigins(t *testing.T) {
	got := parseOrigins(" http://localhost:3000 , ,http://example.com ")
	for _, origin := range []string{"http://localhost:3000", "http://example.com"} {
		if !got[origin] {
			t.Errorf("origin %q not parsed from list", origin)
		}
	}
	if got[""] {
		t.Error("empty origin should be ignored")
	}
}

func TestCORSMiddleware(t *testing.T) {
	ok := func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(http.StatusOK) }

	corsCall := func(origin string) *httptest.ResponseRecorder {
		r := httptest.NewRequest(http.MethodGet, "/api/tasks", nil)
		if origin != "" {
			r.Header.Set("Origin", origin)
		}
		w := httptest.NewRecorder()
		corsMiddleware(ok)(w, r)
		return w
	}

	t.Run("same origin by default", func(t *testing.T) {
		t.Setenv("CORS_ORIGINS", "")
		w := corsCall("http://localhost:3000")
		if got := w.Header().Get("Access-Control-Allow-Origin"); got != "" {
			t.Errorf("unexpected ACAO header %q", got)
		}
	})

	t.Run("explicit origin", func(t *testing.T) {
		t.Setenv("CORS_ORIGINS", "http://localhost:3000, http://example.com")
		w := corsCall("http://localhost:3000")
		if got := w.Header().Get("Access-Control-Allow-Origin"); got != "http://localhost:3000" {
			t.Errorf("ACAO = %q, want exact origin", got)
		}
		if got := w.Header().Get("Vary"); got != "Origin" {
			t.Errorf("Vary = %q, want Origin", got)
		}
		if got := corsCall("http://evil.example").Header().Get("Access-Control-Allow-Origin"); got != "" {
			t.Errorf("ACAO for unknown origin = %q, want empty", got)
		}
	})

	t.Run("wildcard is explicit", func(t *testing.T) {
		t.Setenv("CORS_ORIGINS", "*")
		if got := corsCall("http://evil.example").Header().Get("Access-Control-Allow-Origin"); got != "*" {
			t.Errorf("ACAO = %q, want *", got)
		}
	})
}
