(() => {
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  document.documentElement.classList.add('js');

  // Navigation
  const nav = $('#nav'), toggle = $('.toggle');
  const solid = () => nav.classList.toggle('solid', scrollY > 60);
  addEventListener('scroll', solid, { passive: true }); solid();
  const setMenu = open => { nav.classList.toggle('open', open); toggle.setAttribute('aria-expanded', open); document.body.style.overflow = open ? 'hidden' : ''; };
  toggle.addEventListener('click', () => setMenu(!nav.classList.contains('open')));
  $$('.links a').forEach(a => a.addEventListener('click', () => setMenu(false)));
  addEventListener('keydown', e => { if (e.key === 'Escape' && nav.classList.contains('open')) { setMenu(false); toggle.focus(); } });
  matchMedia('(min-width:1025px)').addEventListener('change', () => setMenu(false));

  // Selectable list with changing picture
  const rows = $$('.pick li');
  const pick = row => rows.forEach(r => {
    const on = r === row, b = $('button', r);
    r.classList.toggle('on', on); b.setAttribute('aria-pressed', on);
    $(`.ways-photo [data-key="${b.dataset.img}"]`).classList.toggle('on', on);
    if (on) $('#ways-cap').textContent = $('.t', r).textContent;
  });
  rows.forEach(r => {
    const b = $('button', r);
    b.addEventListener('click', () => pick(r));
    b.addEventListener('focus', () => pick(r));
    b.addEventListener('pointerenter', e => { if (e.pointerType === 'mouse') pick(r); });
  });

  // Lamps on the river
  const water = $('#water'), line = $('#lamps-line');
  const lines = ['That one can go.', 'There is no hurry.', 'You can put it down for now.', 'Let the river have it.', 'Look how far it has gone already.', 'Stay as long as you like.'];
  let n = 0;
  const lamp = (x, y) => {
    const el = document.createElement('div');
    el.className = 'lamp'; el.innerHTML = '<u></u><b></b><i></i>';
    const h = water.clientHeight, w = water.clientWidth;
    el.style.cssText = `--x:${x * 100}%;--y:${y * 100}%;--dx:${(0.5 - x) * w * 0.55}px;--dy:${-y * h * 0.94}px;--t:${18 + y * 26}s`;
    if (!still) el.addEventListener('animationend', e => { if (e.target === el) el.remove(); });
    water.append(el);
    const all = $$('.lamp', water); if (all.length > 16) all[0].remove();
  };
  const light = (x, y) => { lamp(x, y); line.textContent = lines[n++ % lines.length]; };
  $('#lamps-btn').addEventListener('click', () => light(0.18 + Math.random() * 0.64, 0.42 + Math.random() * 0.25));
  water.addEventListener('click', e => { const r = water.getBoundingClientRect(); light((e.clientX - r.left) / r.width, Math.max(0.12, (e.clientY - r.top) / r.height)); });

  // Gentle reveals; the first lamps are lit when the river comes into view
  const io = new IntersectionObserver(es => es.forEach(e => {
    if (!e.isIntersecting) return;
    io.unobserve(e.target);
    if (e.target.id === 'lamps') [[0.24, 0.5], [0.73, 0.38], [0.57, 0.2], [0.36, 0.14]].forEach(([x, y], i) => setTimeout(lamp, still ? 0 : 500 * i, x, y));
    else e.target.classList.add('in');
  }), { threshold: 0.15 });
  $$('.rv,.stag,#lamps').forEach(el => io.observe(el));
})();
