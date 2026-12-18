const displayButtons = document.querySelectorAll('[data-display]');
const scene = document.querySelector('#workspace-scene');
const status = document.querySelector('#display-status');

for (const button of displayButtons) {
  button.addEventListener('click', () => {
    const isLaptop = button.dataset.display === 'laptop';
    scene.classList.toggle('dock-on-laptop', isLaptop);
    for (const option of displayButtons) {
      option.setAttribute('aria-pressed', String(option === button));
    }
    const display = isLaptop ? 'MacBook' : 'Studio Display';
    status.textContent = `Illustration: Dock on ${display}.`;
    scene.setAttribute('aria-label', `Illustration of an external display and a laptop with a shared pastel landscape wallpaper. The Dock is on the ${isLaptop ? 'laptop' : 'external display'}.`);
  });
}
