if (location.search === '?from=huangyuan-site') {
  history.replaceState(null, '', location.pathname + location.hash);
}

const viewer = document.querySelector('#viewer');
const showMedia = typeof viewer.showModal === 'function';
const movie = viewer.querySelector('video');
const still = viewer.querySelector('img');
const sound = document.querySelector('#sound');
const music = document.querySelector('audio');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const clips = [];

function label(button, text) {
  button.setAttribute('aria-label', text);
  button.title = text;
}

sound.hidden = false;
music.volume = 0.42;
sound.addEventListener('click', () => {
  if (music.paused) music.play().catch(() => label(sound, '重试播放配乐'));
  else music.pause();
});
for (const event of ['play', 'pause']) {
  music.addEventListener(event, () => {
    sound.classList.toggle('playing', !music.paused);
    label(sound, (music.paused ? '播放' : '暂停') + '后勤处配乐');
  });
}

function updatePlayback() {
  for (const clip of clips) {
    const wantsMotion = clip.requested ?? !reduced.matches;
    if (clip.visible && wantsMotion && !document.hidden && !viewer.open) {
      if (clip.video.paused) clip.video.play().catch(() => {});
    } else {
      clip.video.pause();
    }
  }
}

if ('IntersectionObserver' in window) {
  const observer = new IntersectionObserver(entries => {
    for (const entry of entries) {
      const clip = clips.find(item => item.video === entry.target);
      clip.visible = entry.isIntersecting && entry.intersectionRatio >= 0.16;
    }
    updatePlayback();
  }, { threshold: [0, 0.16] });

  for (const reel of document.querySelectorAll('.reel')) {
    const video = reel.querySelector('video');
    const toggle = reel.querySelector('.toggle');
    const name = reel.querySelector('[data-film]').dataset.film;
    const clip = { video, visible: false, requested: null };
    clips.push(clip);
    video.controls = false;
    reel.querySelector('.film-tools').hidden = false;
    toggle.addEventListener('click', () => {
      clip.requested = video.paused;
      updatePlayback();
    });
    for (const event of ['play', 'pause']) {
      video.addEventListener(event, () => {
        toggle.classList.toggle('playing', !video.paused);
        label(toggle, (video.paused ? '播放' : '暂停') + name);
      });
    }
    observer.observe(video);
  }
  document.addEventListener('visibilitychange', updatePlayback);
  reduced.addEventListener?.('change', updatePlayback);
}

let resumeMusic = false;
function expand(link) {
  if (viewer.open) return;
  const title = link.dataset.film || link.dataset.picture;
  viewer.querySelector('strong').textContent = title;
  viewer.setAttribute('aria-label', title);
  viewer.showModal();
  updatePlayback();
  if (link.dataset.film) {
    const trailer = link.id === 'trailer';
    resumeMusic = trailer && !music.paused;
    if (resumeMusic) music.pause();
    movie.poster = trailer ? 'media/gate.webp' : link.closest('figure').querySelector('video').poster;
    movie.src = link.href;
    movie.hidden = false;
    movie.loop = !trailer;
    movie.muted = !trailer;
    movie.setAttribute('aria-label', title);
    movie.play().catch(() => {});
  } else {
    still.alt = link.querySelector('img').alt;
    still.src = link.href;
    still.hidden = false;
  }
}
if (showMedia) {
  for (const link of document.querySelectorAll('[data-film], [data-picture]')) {
    link.addEventListener('click', event => {
      if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      expand(link);
    });
  }
  viewer.querySelector('button').addEventListener('click', () => viewer.close());
  viewer.addEventListener('click', event => {
    if (event.target === viewer) viewer.close();
  });
  viewer.addEventListener('close', () => {
    movie.pause();
    movie.removeAttribute('src');
    movie.load();
    still.removeAttribute('src');
    still.hidden = movie.hidden = true;
    if (resumeMusic) music.play().catch(() => {});
    resumeMusic = false;
    updatePlayback();
    if (location.hash === '#trailer') history.replaceState(null, '', location.pathname + location.search);
  });
}

const tablist = document.querySelector('.tabs');
const tabs = [...tablist.querySelectorAll('button')];
function select(tab) {
  for (const button of tabs) {
    const active = button === tab;
    button.setAttribute('aria-selected', active);
    button.tabIndex = active ? 0 : -1;
    document.getElementById(button.getAttribute('aria-controls')).hidden = !active;
  }
}
tablist.setAttribute('role', 'tablist');
for (const [index, tab] of tabs.entries()) {
  const panel = document.getElementById(tab.getAttribute('aria-controls'));
  panel.setAttribute('role', 'tabpanel');
  panel.setAttribute('aria-labelledby', tab.id);
  tab.setAttribute('role', 'tab');
  tab.addEventListener('click', () => select(tab));
  tab.addEventListener('keydown', event => {
    const target = {
      ArrowLeft: (index + tabs.length - 1) % tabs.length,
      ArrowRight: (index + 1) % tabs.length, Home: 0, End: tabs.length - 1
    }[event.key];
    if (target === undefined) return;
    event.preventDefault();
    select(tabs[target]);
    tabs[target].focus();
  });
}
tablist.hidden = false;
select(tabs[0]);

function visitSection() {
  const tab = tabs.find(t => '#' + t.getAttribute('aria-controls') === location.hash);
  if (tab) {
    select(tab);
    document.querySelector('#systems').scrollIntoView();
  } else if (showMedia && location.hash === '#trailer') {
    expand(document.querySelector('#trailer'));
  }
}
window.addEventListener('hashchange', visitSection);
visitSection();
