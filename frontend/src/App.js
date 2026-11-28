import React, { useCallback, useEffect, useState } from 'react';
import axios from 'axios';
import './App.css';

const API_BASE = '/api/tasks';

function App() {
  const [tasks, setTasks] = useState([]);
  const [newTask, setNewTask] = useState('');
  const [editingId, setEditingId] = useState(null);
  const [editText, setEditText] = useState('');
  const [errorMessage, setErrorMessage] = useState('');
  const [loading, setLoading] = useState(true);

  const fetchTasks = useCallback(async () => {
    try {
      const res = await axios.get(API_BASE);
      if (!Array.isArray(res.data)) {
        throw new Error('API вернул не массив');
      }
      setTasks(res.data);
      setErrorMessage('');
    } catch (err) {
      console.error('Ошибка загрузки:', err);
      setErrorMessage('Ошибка загрузки задач');
      setTasks([]);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchTasks();
  }, [fetchTasks]);

  const reportError = (err, message) => {
    console.error(message, err);
    setErrorMessage(message);
  };

  const addTask = async () => {
    const title = newTask.trim();
    if (!title) return;

    try {
      const { data } = await axios.post(API_BASE, { title });
      if (data && data.id) {
        // Ответ бэкенда — источник правды: не делаем лишний GET и не ловим гонки.
        setTasks((prev) => [...prev, data]);
      } else {
        await fetchTasks();
      }
      setNewTask('');
      setErrorMessage('');
    } catch (err) {
      reportError(err, 'Ошибка добавления задачи');
    }
  };

  const deleteTask = async (id) => {
    try {
      await axios.delete(`${API_BASE}/${id}`);
      setTasks((prev) => prev.filter((task) => task.id !== id));
      if (editingId === id) setEditingId(null);
      setErrorMessage('');
    } catch (err) {
      reportError(err, 'Ошибка удаления задачи');
    }
  };

  const updateTask = async (id, changes) => {
    try {
      const { data } = await axios.put(`${API_BASE}/${id}`, changes);
      setTasks((prev) =>
        prev.map((task) => (task.id === id ? { ...task, ...data } : task))
      );
      setErrorMessage('');
    } catch (err) {
      reportError(err, 'Ошибка обновления задачи');
    }
  };

  const startEdit = (task) => {
    setEditingId(task.id);
    setEditText(task.title);
  };

  const saveEdit = async (id) => {
    const title = editText.trim();
    if (!title) {
      setErrorMessage('Название задачи не может быть пустым');
      return;
    }

    try {
      const { data } = await axios.put(`${API_BASE}/${id}`, { title });
      setTasks((prev) =>
        prev.map((task) => (task.id === id ? { ...task, ...data } : task))
      );
      setEditingId(null);
      setErrorMessage('');
    } catch (err) {
      reportError(err, 'Ошибка сохранения задачи');
    }
  };

  const clearAllTasks = async () => {
    if (!window.confirm('Удалить все задачи? Это действие нельзя отменить.')) return;

    try {
      await axios.delete(API_BASE);
      setTasks([]);
      setEditingId(null);
      setErrorMessage('');
    } catch (err) {
      reportError(err, 'Ошибка очистки задач');
    }
  };

  const completedCount = tasks.filter((task) => task.completed).length;

  return (
    <div className="App">
      <div className="header">
        <h1>📋 Менеджер задач</h1>
        <div className="subtitle">React + Go + PostgreSQL + Docker</div>
      </div>

      <div className="add-form">
        <input
          type="text"
          value={newTask}
          onChange={(e) => setNewTask(e.target.value)}
          onKeyDown={(e) => e.key === 'Enter' && addTask()}
          placeholder="Новая задача..."
          aria-label="Новая задача"
        />
        <button onClick={addTask}>➕ Добавить</button>
      </div>

      {errorMessage && (
        <div className="error-message" role="alert">{errorMessage}</div>
      )}

      <div className="stats-bar">
        <span className="task-count">📌 Всего: {tasks.length} | ✅ Выполнено: {completedCount}</span>
        {tasks.length > 0 && (
          <button className="clear-btn" onClick={clearAllTasks}>🗑 Очистить всё</button>
        )}
      </div>

      {loading && <p className="loading">Загрузка задач...</p>}
      {!loading && tasks.length === 0 && !errorMessage && (
        <p className="empty-state">Пока нет задач — добавьте первую 👆</p>
      )}

      <ul className="tasks-list">
        {tasks.map((task) => (
          <li key={task.id} className={task.completed ? 'completed' : ''}>
            {editingId === task.id ? (
              <input
                className="edit-input"
                type="text"
                value={editText}
                onChange={(e) => setEditText(e.target.value)}
                onBlur={() => saveEdit(task.id)}
                onKeyDown={(e) => e.key === 'Enter' && saveEdit(task.id)}
                aria-label={`Редактировать: ${task.title}`}
                autoFocus
              />
            ) : (
              <>
                <input
                  className="task-checkbox"
                  type="checkbox"
                  checked={task.completed}
                  onChange={() => updateTask(task.id, { completed: !task.completed })}
                  aria-label={`Выполнено: ${task.title}`}
                />
                <span className="task-title" onDoubleClick={() => startEdit(task)}>
                  {task.title}
                </span>
                <button className="edit-btn" onClick={() => startEdit(task)}>✏️</button>
                <button className="delete-btn" onClick={() => deleteTask(task.id)}>🗑️</button>
              </>
            )}
          </li>
        ))}
      </ul>
    </div>
  );
}

export default App;
