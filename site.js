/* Chameleon site — small progressive enhancements, no dependencies. */
(() => {
  document.documentElement.classList.add('js');

  /* Mobile menu: close after choosing a link, clicking outside, or Escape. */
  const navMore = document.querySelector('.nav-more');
  if (navMore) {
    const closeMenu = () => { navMore.open = false; };
    navMore.querySelectorAll('a').forEach((link) => {
      link.addEventListener('click', closeMenu);
    });
    document.addEventListener('click', (event) => {
      if (navMore.open && !navMore.contains(event.target)) closeMenu();
    });
    document.addEventListener('keydown', (event) => {
      if (event.key === 'Escape' && navMore.open) {
        closeMenu();
        const summary = navMore.querySelector('summary');
        if (summary) summary.focus();
      }
    });
  }

  /* Copy buttons for the Sileo repository URL and checksums. */
  const copyText = async (text) => {
    if (navigator.clipboard && window.isSecureContext) {
      try {
        await navigator.clipboard.writeText(text);
        return true;
      } catch (_) {
        /* fall through to the legacy path */
      }
    }
    const area = document.createElement('textarea');
    area.value = text;
    area.setAttribute('readonly', '');
    area.style.position = 'fixed';
    area.style.top = '-1000px';
    area.style.opacity = '0';
    document.body.appendChild(area);
    area.select();
    let copied = false;
    try {
      copied = document.execCommand('copy');
    } catch (_) {
      copied = false;
    }
    area.remove();
    return copied;
  };

  document.querySelectorAll('[data-copy]').forEach((button) => {
    const label = button.querySelector('[data-copy-label]') || button;
    const original = label.textContent;
    let resetTimer;
    button.addEventListener('click', async () => {
      const copied = await copyText(button.getAttribute('data-copy') || '');
      label.textContent = copied ? 'Copied' : 'Copy failed';
      button.classList.toggle('is-copied', copied);
      window.clearTimeout(resetTimer);
      resetTimer = window.setTimeout(() => {
        label.textContent = original;
        button.classList.remove('is-copied');
      }, 2000);
    });
  });

  /* Screenshot lightbox. Without JavaScript (or without <dialog>), the gallery
     links open the JPEG files directly as before. */
  const dialog = document.getElementById('lightbox');
  const figures = Array.from(document.querySelectorAll('.shot'));
  if (dialog && figures.length && typeof dialog.showModal === 'function') {
    const image = dialog.querySelector('.lightbox-image');
    const caption = dialog.querySelector('.lightbox-caption');
    const previous = dialog.querySelector('[data-lightbox-prev]');
    const next = dialog.querySelector('[data-lightbox-next]');
    const closeButton = dialog.querySelector('[data-lightbox-close]');
    let index = 0;

    const render = () => {
      const figure = figures[index];
      const figureImage = figure.querySelector('img');
      const figureCaption = figure.querySelector('figcaption');
      image.src = figureImage.currentSrc || figureImage.src;
      image.alt = figureImage.alt;
      caption.innerHTML = `<span class="lightbox-count">${index + 1} / ${figures.length}</span>${figureCaption.innerHTML}`;
      previous.disabled = index === 0;
      next.disabled = index === figures.length - 1;
    };

    const preload = (position) => {
      if (position < 0 || position >= figures.length) return;
      const preloadImage = new Image();
      preloadImage.src = figures[position].querySelector('img').src;
    };

    const open = (position) => {
      index = position;
      render();
      preload(index + 1);
      preload(index - 1);
      dialog.showModal();
    };

    figures.forEach((figure, position) => {
      const link = figure.querySelector('.shot-frame');
      if (!link) return;
      link.addEventListener('click', (event) => {
        if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey || event.button !== 0) return;
        event.preventDefault();
        open(position);
      });
    });

    previous.addEventListener('click', () => {
      if (index > 0) {
        index -= 1;
        render();
        preload(index - 1);
        preload(index + 1);
      }
    });
    next.addEventListener('click', () => {
      if (index < figures.length - 1) {
        index += 1;
        render();
        preload(index - 1);
        preload(index + 1);
      }
    });
    closeButton.addEventListener('click', () => dialog.close());
    dialog.addEventListener('click', (event) => {
      if (event.target === dialog) dialog.close();
    });
    dialog.addEventListener('keydown', (event) => {
      if (event.key === 'ArrowLeft' && index > 0) {
        index -= 1;
        render();
        preload(index - 1);
        preload(index + 1);
      } else if (event.key === 'ArrowRight' && index < figures.length - 1) {
        index += 1;
        render();
        preload(index - 1);
        preload(index + 1);
      }
    });
  }

  /* Highlight the section currently in view in the desktop navigation. */
  const navLinks = new Map();
  document.querySelectorAll('.site-nav .nav-link[href^="#"]').forEach((link) => {
    const id = link.getAttribute('href').slice(1);
    if (id) navLinks.set(id, link);
  });
  if (navLinks.size && 'IntersectionObserver' in window) {
    const sections = Array.from(navLinks.keys())
      .map((id) => document.getElementById(id))
      .filter(Boolean);
    const ratios = new Map();

    const observer = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        ratios.set(entry.target.id, entry.isIntersecting ? entry.intersectionRatio : 0);
      });
      let activeId = '';
      let highest = 0;
      ratios.forEach((ratio, id) => {
        if (ratio > highest) {
          highest = ratio;
          activeId = id;
        }
      });
      navLinks.forEach((link, id) => {
        const active = id === activeId;
        link.classList.toggle('is-active', active);
        if (active) link.setAttribute('aria-current', 'location');
        else link.removeAttribute('aria-current');
      });
    }, { rootMargin: '-18% 0px -55% 0px', threshold: [0, 0.05, 0.15, 0.3, 0.5, 0.75, 1] });

    sections.forEach((section) => observer.observe(section));
  }
})();
