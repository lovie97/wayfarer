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
  const label = button.querySelector('.copy-label');
  const originalLabel = label.textContent;
  const contentKind = button.dataset.copyKind === 'link' ? 'Download link' : 'Command';
  let feedbackTimeout;
  button.addEventListener('click', async () => {
    window.clearTimeout(feedbackTimeout);
    try {
      await navigator.clipboard.writeText(button.dataset.copy);
      label.textContent = 'Copied';
      copyStatus.textContent = `${contentKind} copied. Paste it into ${button.dataset.copyTarget || 'your terminal'}.`;
    } catch {
      const source = button.dataset.copySource
        ? document.getElementById(button.dataset.copySource)
        : button.closest('.command').querySelector('code');
      source.hidden = false;
      const range = document.createRange();
      range.selectNodeContents(source.querySelector('code') || source);
      const selection = window.getSelection();
      selection.removeAllRanges();
      selection.addRange(range);
      label.textContent = 'Selected';
      copyStatus.textContent = `${contentKind} selected. Use your device’s Copy action.`;
    }
    feedbackTimeout = window.setTimeout(() => { label.textContent = originalLabel; }, 2500);
  });
});

function applyStartingPoint() {
  if (location.hash === '#have-sidestore') selectTab(document.getElementById('tab-existing'));
}
window.addEventListener('hashchange', applyStartingPoint);
applyStartingPoint();

// Direct help links reveal their answer before scrolling to it.
function revealLinkedHelp() {
  if (!location.hash) return;
  const target = document.getElementById(location.hash.slice(1));
  const help = target?.matches('details') ? target : target?.closest('details');
  if (help) help.open = true;
}
window.addEventListener('hashchange', revealLinkedHelp);
document.querySelectorAll('a[href^="#help-"]').forEach((link) => {
  link.addEventListener('click', () => {
    const target = document.getElementById(link.hash.slice(1));
    if (target?.matches('details')) target.open = true;
  });
});
revealLinkedHelp();
