const tabs = [...document.querySelectorAll('[role="tab"]')];
const panels = [...document.querySelectorAll('[role="tabpanel"]')];

function selectTab(tab, focus = false) {
  tabs.forEach((item) => {
    const selected = item === tab;
    item.setAttribute('aria-selected', String(selected));
    item.tabIndex = selected ? 0 : -1;
  });
  panels.forEach((panel) => { panel.hidden = panel.id !== tab.getAttribute('aria-controls'); });
  if (focus) tab.focus();
}

tabs.forEach((tab, index) => {
  tab.addEventListener('click', () => selectTab(tab));
  tab.addEventListener('keydown', (event) => {
    if (!['ArrowLeft', 'ArrowRight', 'Home', 'End'].includes(event.key)) return;
    event.preventDefault();
    const next = event.key === 'Home' ? 0 : event.key === 'End' ? tabs.length - 1 : (index + (event.key === 'ArrowRight' ? 1 : -1) + tabs.length) % tabs.length;
    selectTab(tabs[next], true);
  });
});

document.querySelectorAll('[data-select-tab]').forEach((link) => {
  link.addEventListener('click', (event) => {
    const tab = document.getElementById(link.dataset.selectTab);
    if (!tab) return;
    event.preventDefault();
    selectTab(tab, true);
    tab.closest('section').scrollIntoView({ behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
  });
});

const copyStatus = document.getElementById('copy-status');
document.querySelectorAll('[data-copy]').forEach((button) => {
  button.addEventListener('click', async () => {
    const label = button.querySelector('.copy-label');
    try {
      await navigator.clipboard.writeText(button.dataset.copy);
      label.textContent = 'Copied';
      copyStatus.textContent = `Command copied. Paste it into ${button.dataset.copyTarget || 'your terminal'}.`;
      window.setTimeout(() => { label.textContent = 'Copy'; }, 1800);
    } catch {
      const code = button.closest('.command').querySelector('code');
      const range = document.createRange();
      range.selectNodeContents(code);
      const selection = window.getSelection();
      selection.removeAllRanges();
      selection.addRange(range);
      label.textContent = 'Selected';
      copyStatus.textContent = 'Command selected. Use your device’s Copy action.';
      window.setTimeout(() => { label.textContent = 'Copy'; }, 2500);
    }
  });
});

function applyStartingPoint() {
  if (location.hash === '#have-sidestore') selectTab(document.getElementById('tab-existing'));
}
window.addEventListener('hashchange', applyStartingPoint);
applyStartingPoint();

function revealRecoveryStep() {
  if (location.hash !== "#recover-sideinstaller") return;
  const step = document.getElementById("recover-sideinstaller");
  if (step) {
    step.open = true;
    const firstStep = step.querySelector("details.step");
    if (firstStep) firstStep.open = true;
    step.scrollIntoView({ behavior: "auto", block: "start" });
  }
}
window.addEventListener("hashchange", revealRecoveryStep);
revealRecoveryStep();
