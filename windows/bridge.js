'use strict';
// Only embedded by the Windows host, before the shared calendar script.
(() => {
  const pending = new Map();
  let serial = 0;
  const postMessage = payload => new Promise((resolve, reject) => {
    const id = ++serial;
    pending.set(id, {resolve, reject});
    window.chrome.webview.postMessage({id, ...payload});
  });
  window.chrome.webview.addEventListener('message', ({data}) => {
    const promise = pending.get(data.id);
    if (!promise) return;
    pending.delete(data.id);
    if (data.error) promise.reject(new Error(data.error));
    else promise.resolve(data.value);
  });
  window.plannerPost = postMessage;
  const menu = document.querySelector('#options summary');
  menu.dataset.enLabel = 'Backup, print and updates';
  menu.setAttribute('aria-label', '备份、打印与更新');
  const backup = document.getElementById('backups');
  backup.textContent = '打开备份文件夹';
  backup.dataset.en = 'Open backups folder';
  const update = document.createElement('button');
  update.id = 'updates';
  update.textContent = '检查更新…';
  update.dataset.en = 'Check for Updates…';
  update.onclick = () => postMessage({action:'updates'}).catch(e => alert(e.message));
  backup.parentElement.appendChild(update);
  const keys = {t:'today','[':'prev',']':'next',s:'save',o:'restore',p:'print'};
  window.addEventListener('keydown', e => {
    if (!e.ctrlKey || e.altKey || e.shiftKey) return;
    const id = keys[e.key.toLowerCase()];
    if (!id) return;
    e.preventDefault();
    if (!document.querySelector('dialog[open]') && !document.body.inert)
      document.getElementById(id).click();
  });
})();
