const KEY = 'drowned-shrine-save-v1';
const fresh = () => ({ version: 1, classes: ['stormbinder', 'tidecaller'], levelsDone: [], bossesDone: [], raidsWon: 0, essence: 0, scrap: 60, upgrades: [{}, {}], buildings: [], secrets: [] });
export function createSave() {
  let data = fresh();
  try { const old = JSON.parse(localStorage.getItem(KEY)); if (old?.version === 1) data = { ...data, ...old }; } catch {}
  return {
    data,
    write() { try { localStorage.setItem(KEY, JSON.stringify(data)); } catch {} },
    reset() { Object.assign(data, fresh()); this.write(); },
    exists() { try { return !!localStorage.getItem(KEY); } catch { return false; } },
  };
}
