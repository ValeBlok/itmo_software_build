// Фронтенд ходит на относительный путь /api — nginx сам проксирует его в бэкенд.
// Поэтому фронтенду не нужно знать адрес бэкенда.
const API = "/api";

const list = document.getElementById("todos");
const form = document.getElementById("new-todo");
const input = document.getElementById("title");
const errorBox = document.getElementById("error");

async function api(path, options = {}) {
  const res = await fetch(API + path, {
    headers: { "Content-Type": "application/json" },
    ...options,
  });
  if (!res.ok) throw new Error(`${res.status} ${res.statusText}`);
  return res.status === 204 ? null : res.json();
}

function showError(err) {
  errorBox.textContent = "Ошибка: " + err.message;
  errorBox.hidden = false;
}

function render(todos) {
  list.innerHTML = "";
  for (const todo of todos) {
    const li = document.createElement("li");
    if (todo.done) li.classList.add("done");

    const checkbox = document.createElement("input");
    checkbox.type = "checkbox";
    checkbox.checked = todo.done;
    checkbox.onchange = () =>
      api(`/todos/${todo.id}`, {
        method: "PATCH",
        body: JSON.stringify({ done: checkbox.checked }),
      }).then(load, showError);

    const span = document.createElement("span");
    span.textContent = todo.title;

    const del = document.createElement("button");
    del.textContent = "✕";
    del.className = "delete";
    del.onclick = () => api(`/todos/${todo.id}`, { method: "DELETE" }).then(load, showError);

    li.append(checkbox, span, del);
    list.append(li);
  }
}

async function load() {
  try {
    render(await api("/todos"));
    errorBox.hidden = true;
  } catch (err) {
    showError(err);
  }
}

async function loadInfo() {
  try {
    const info = await api("/info");
    document.getElementById("backend-host").textContent = info.hostname;
    document.getElementById("backend-version").textContent = info.version;
  } catch (err) {
    showError(err);
  }
}

form.onsubmit = async (e) => {
  e.preventDefault();
  try {
    await api("/todos", { method: "POST", body: JSON.stringify({ title: input.value }) });
    input.value = "";
    load();
  } catch (err) {
    showError(err);
  }
};

document.getElementById("refresh-info").onclick = loadInfo;

load();
loadInfo();
