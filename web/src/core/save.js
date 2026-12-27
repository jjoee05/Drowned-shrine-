// One save for both players. Kept twice: in the page's own storage, and as a real file on the console (the app writes
// save.json with a backup, see xbox/MainPage.xaml.cs). The newer one wins at start. Any module may add its own fields to data.
const KEY = 'drowned-shrine-save-v1', EVERY = 45000;
const fresh = () => ({ version: 1, classes: ['stormbinder', 'tidecaller'], levelsDone: [], bossesDone: [], raidsWon: 0, essence: 0, scrap: 60, upgrades: [{}, {}], buildings: [], secrets: [] });
const read = (text) => { try { const d = JSON.parse(text); return d?.version === 1 ? d : null; } catch { return null; } };
export function createSave() {
  let here = null; try { here = read(localStorage.getItem(KEY)); } catch {}
  const file = read(window.__saved), old = !file ? here : !here ? file : (file.savedAt || 0) >= (here.savedAt || 0) ? file : here;
  const data = { ...fresh(), ...(old || {}) }; let had = !!old, last = '';
  const save = {
    data, onwrite: null,
    write() {
      data.savedAt = Date.now(); const text = JSON.stringify(data); had = true; last = JSON.stringify({ ...data, savedAt: 0 });
      try { localStorage.setItem(KEY, text); } catch {} window.__tell?.('save ' + text); save.onwrite?.();
    },
    // A new game keeps only the settings.
    reset() { const settings = data.settings; for (const k of Object.keys(data)) delete data[k]; Object.assign(data, fresh()); if (settings) data.settings = settings; save.write(); },
    exists: () => had,
  };
  setInterval(() => { if (data.started && JSON.stringify({ ...data, savedAt: 0 }) !== last) save.write(); }, EVERY); // whatever changed without anyone asking
  return save;
}
