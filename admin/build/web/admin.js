// Browser-side helpers for the Flutter admin: the formatted-text editor and the image picker.
(function () {
  'use strict';

  const css = `
.sk-ed{position:relative;box-sizing:border-box;width:100%;border:1px solid #c4c4c4;border-radius:2px;background:#fff;color:#495057;font:400 13px/1.5 Poppins,sans-serif}
.sk-ed *{box-sizing:border-box}
.sk-ed-bar{display:flex;align-items:center;height:38px;padding:0 4px;background:#fafafa;border-bottom:1px solid #c4c4c4;user-select:none;overflow:hidden}
.sk-ed-grow{flex:1}
.sk-ed-sep{flex:none;width:1px;height:30px;margin:0 4px 0 0;background:#c4c4c4}
.sk-ed button,.sk-ed-pop button{flex:none;display:flex;align-items:center;justify-content:center;height:30px;min-width:30px;margin:0 4px 0 0;padding:0 5px;border:1px solid transparent;border-radius:2px;background:transparent;color:#333;font:13px Helvetica,Arial,sans-serif;cursor:pointer}
.sk-ed button:hover:enabled,.sk-ed-pop button:hover:enabled{background:#e6e6e6}
.sk-ed button.on,.sk-ed-pop button.on{background:#dedede}
.sk-ed button:disabled,.sk-ed-pop button:disabled{color:#333;opacity:.5;cursor:default}
.sk-ed svg,.sk-ed-pop svg{width:20px;height:20px;fill:none;stroke:currentColor;stroke-width:1.6;stroke-linecap:round;stroke-linejoin:round}
.sk-ed button.sk-ed-drop,.sk-ed-pop button.sk-ed-drop{width:53px;justify-content:space-between}
.sk-ed button.sk-ed-drop svg+svg,.sk-ed-pop button.sk-ed-drop svg+svg,.sk-ed button.sk-ed-head svg{width:11px;height:11px;stroke-width:3}
.sk-ed button.sk-ed-head{flex:0 1 138px;min-width:90px;padding:0 9px;justify-content:space-between}
.sk-ed-body{min-height:42px;padding:0 8px;outline:0;overflow-wrap:break-word;cursor:text}
.sk-ed-body>:first-child{margin-top:13px}.sk-ed-body>:last-child{margin-bottom:10px}
.sk-ed-body p{margin:0 0 16px}
.sk-ed-body h2,.sk-ed-body h3,.sk-ed-body h4{margin:0 0 8px;font-weight:600;line-height:1.2}
.sk-ed-body h2{font-size:26px}.sk-ed-body h3{font-size:22.75px}.sk-ed-body h4{font-size:19.5px}
.sk-ed-body ul,.sk-ed-body ol{margin:0 0 16px;padding-left:32px}
.sk-ed-body blockquote{margin:0 0 16px;padding:0 19px;border-left:5px solid #ccc;font-style:italic}
.sk-ed-body a{color:#556ee6;text-decoration:underline}
.sk-ed-body img{max-width:100%;height:auto}
.sk-ed-body table{border-collapse:collapse;margin:12px auto;min-width:50%}
.sk-ed-body td,.sk-ed-body th{border:1px solid #bfbfbf;padding:5px;min-width:26px}
.sk-ed-body iframe{display:block;width:100%;max-width:560px;aspect-ratio:16/9;border:0;margin:0 0 16px;pointer-events:none}
.sk-ed-body strong,.sk-ed-body b{font-weight:700}
.sk-ed-focus{border-color:#1f89f9}
.sk-ed-pop{position:fixed;z-index:2147483000;box-sizing:border-box;padding:4px;border:1px solid #c4c4c4;border-radius:2px;background:#fff;box-shadow:0 1px 2px 1px rgba(0,0,0,.15);color:#333;font:13px Helvetica,Arial,sans-serif;transform-origin:0 0}
.sk-ed-pop.menu button{display:flex;justify-content:flex-start;width:180px;height:auto;padding:9px;margin:0}
.sk-ed-pop.tools{display:flex;flex-wrap:wrap;max-width:calc(100vw - 8px)}
.sk-ed-pop.tools button:last-child{margin-right:0}
.sk-ed-pop form{display:flex;align-items:center;padding:4px}
.sk-ed-pop input{width:240px;height:30px;padding:0 8px;margin-right:6px;border:1px solid #c4c4c4;border-radius:2px;font:13px Helvetica,Arial,sans-serif;outline:0}
.sk-ed-pop input:focus{border-color:#1f89f9}
.sk-ed-pop .ok{color:#008a00}.sk-ed-pop .no{color:#db3700}
.sk-ed-grid{display:grid;grid-template-columns:repeat(10,13px);gap:3px;padding:6px 6px 2px}
.sk-ed-grid i{width:13px;height:13px;border:1px solid #c4c4c4;border-radius:1px}
.sk-ed-grid i.on{border-color:#1f89f9;background:#e9f4ff}
.sk-ed-size{padding:3px;text-align:center}
`;

  const svg = (d, extra) => `<svg viewBox="0 0 20 20" aria-hidden="true">${d.split('|').map((p) => `<path d="${p}"/>`).join('')}${extra || ''}</svg>`;
  const chevron = svg('M3 7l7 7 7-7');
  const icons = {
    bold: '<b style="font:800 19px Arial">B</b>',
    italic: '<i style="font:italic 500 20px Georgia,serif">I</i>',
    link: svg('M8.5 11.5a3.6 3.6 0 0 0 5.2 0l2.6-2.7a3.6 3.6 0 0 0-5.2-5.1l-1.4 1.4|M11.5 8.5a3.6 3.6 0 0 0-5.2 0l-2.6 2.7a3.6 3.6 0 0 0 5.2 5.1l1.4-1.4'),
    ul: svg('M8 6h10|M8 14h10', '<circle cx="3" cy="6" r="1.4" fill="currentColor"/><circle cx="3" cy="14" r="1.4" fill="currentColor"/>'),
    ol: svg('M8 6h10|M8 14h10|M2 4l1.4-1v5|M1.8 12.6c.6-1.2 2.6-1 2.4.4-.1.9-2.4 2.5-2.4 3.4h2.6'),
    outdent: svg('M3 3.5h15|M9 8h9|M9 12h9|M3 16.5h15|M5 7.8L2.6 10 5 12.2z'),
    indent: svg('M3 3.5h15|M9 8h9|M9 12h9|M3 16.5h15|M2.6 7.8L5 10l-2.4 2.2z'),
    image: svg('M2 3.5h16v13H2z|M3 15l4.5-5 3.5 4 2.5-2.5L17 15', '<circle cx="13" cy="7.5" r="1.4" fill="currentColor"/>'),
    quote: svg('', '<path fill="currentColor" stroke="none" d="M3 10.4c0-3.200 1.800-5.500 5.200-6.400v2.400C6.700 7 6 8 6 9.200h2.400V15H3zM11 10.400c0-3.200 1.800-5.500 5.200-6.400v2.400c-1.500.6-2.200 1.600-2.200 2.800h2.400V15H11z"/>'),
    table: svg('M2 3.500h16v13H2z|M2 8h16|M2 12.200h16|M7.300 4v12.500|M12.700 4v12.500'),
    media: svg('M2 3.500h16v13H2z|M4.600 3.500v13|M15.400 3.500v13', '<path fill="currentColor" d="M8.300 7.300v5.400L12.500 10z"/>'),
    undo: svg('M6 4L3 7l3 3|M3.500 7H13a4 4 0 0 1 0 8h-2'),
    redo: svg('M14 4l3 3-3 3|M16.500 7H7a4 4 0 0 0 0 8h2'),
    more: svg('', '<g fill="currentColor" stroke="none"><circle cx="10" cy="4" r="1.6"/><circle cx="10" cy="10" r="1.6"/><circle cx="10" cy="16" r="1.6"/></g>'),
    ok: svg('M4 10.500l4 4 8-9'),
    no: svg('M5 5l10 10|M15 5L5 15'),
    unlink: svg('M8.500 11.500a3.600 3.600 0 0 0 5.200 0l2.600-2.700a3.600 3.600 0 0 0-5.200-5.100l-1.400 1.400|M11.500 8.500a3.600 3.600 0 0 0-5.200 0l-2.600 2.700a3.600 3.600 0 0 0 5.200 5.100l1.400-1.400|M3 3l14 14'),
  };

  // Only what the toolbar can produce survives, whether it was pasted or loaded.
  const allowed = {
    P: [], H2: [], H3: [], H4: [], STRONG: [], B: [], EM: [], I: [], BR: [], UL: [], OL: [], LI: [], BLOCKQUOTE: [],
    A: ['href'], IMG: ['src', 'alt'], IFRAME: ['src'],
    TABLE: [], THEAD: [], TBODY: [], TR: [], TD: ['colspan', 'rowspan'], TH: ['colspan', 'rowspan'],
  };
  const video = /^https:\/\/www\.youtube-nocookie\.com\/embed\/[\w-]{11}$/;
  const safe = {
    href: (v) => /^(https?:|mailto:|tel:)/i.test(v),
    src: (v, tag) => (tag === 'IFRAME' ? video.test(v) : /^(https?:|data:image\/(png|jpe?g|gif|webp);base64,)/i.test(v)),
  };

  function sanitize(html) {
    const body = new DOMParser().parseFromString(html || '', 'text/html').body;
    const walk = (node) => {
      for (const child of [...node.childNodes]) {
        if (child.nodeType === 3) continue;
        if (child.nodeType !== 1 || /^(SCRIPT|STYLE|TITLE|TEMPLATE|SVG|MATH)$/i.test(child.tagName)) {
          child.remove();
          continue;
        }
        walk(child);
        const attrs = allowed[child.tagName];
        if (!attrs) {
          if (child.tagName === 'DIV' && !child.querySelector('p,ul,ol,h2,h3,h4,table,blockquote')) {
            const p = document.createElement('p');
            p.append(...child.childNodes);
            child.replaceWith(p);
          } else {
            child.replaceWith(...child.childNodes);
          }
          continue;
        }
        for (const a of [...child.attributes]) {
          if (!attrs.includes(a.name) || (safe[a.name] && !safe[a.name](a.value, child.tagName))) child.removeAttribute(a.name);
        }
        // The browser leaves empty paragraphs behind when it splits one around a list or table.
        if ((/^(IMG|IFRAME)$/.test(child.tagName) && !child.getAttribute('src')) || (child.tagName === 'P' && !child.firstChild)) child.remove();
      }
    };
    walk(body);
    return body.innerHTML;
  }

  const youtubeId = (text) => {
    const m = /(?:youtu\.be\/|[?&]v=|\/embed\/|\/shorts\/|\/live\/)([\w-]{11})(?![\w-])/.exec(text) || /^([\w-]{11})$/.exec(text.trim());
    return m ? m[1] : null;
  };
  const escapeHtml = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

  let closePopup = () => {};

  // Flutter listens for keys on window too and would swallow spaces and arrows typed here.
  // This runs before it because the script loads first.
  for (const type of ['keydown', 'keyup', 'keypress']) {
    window.addEventListener(type, (e) => {
      if (!(e.target instanceof Element) || !e.target.closest('.sk-ed,.sk-ed-pop')) return;
      if (type === 'keydown' && e.key === 'Escape') closePopup();
      e.stopImmediatePropagation();
    }, true);
  }

  function popup(anchor, className, fill) {
    closePopup();
    const pop = document.createElement('div');
    pop.className = `sk-ed-pop ${className}`;
    fill(pop);
    document.body.append(pop);
    const at = anchor.getBoundingClientRect();
    const scale = at.width / anchor.offsetWidth || 1;
    pop.style.transform = `scale(${scale})`;
    pop.style.left = `${Math.max(4, Math.min(at.left, innerWidth - pop.offsetWidth * scale - 4))}px`;
    const below = at.bottom + 2;
    pop.style.top = `${below + pop.offsetHeight * scale > innerHeight ? Math.max(4, at.top - pop.offsetHeight * scale - 2) : below}px`;
    const outside = (e) => {
      if (!pop.contains(e.target) && !anchor.contains(e.target)) closePopup();
    };
    const moved = () => closePopup();
    window.addEventListener('pointerdown', outside, true);
    window.addEventListener('wheel', moved, { capture: true, passive: true });
    window.addEventListener('resize', moved);
    closePopup = () => {
      closePopup = () => {};
      pop.remove();
      window.removeEventListener('pointerdown', outside, true);
      window.removeEventListener('wheel', moved, { capture: true });
      window.removeEventListener('resize', moved);
    };
    return pop;
  }

  function createEditor(host, html, onHeight, onChange) {
    if (!document.getElementById('sk-ed-css')) {
      const style = document.createElement('style');
      style.id = 'sk-ed-css';
      style.textContent = css;
      document.head.append(style);
    }
    const root = document.createElement('div');
    root.className = 'sk-ed';
    const bar = document.createElement('div');
    bar.className = 'sk-ed-bar';
    const body = document.createElement('div');
    body.className = 'sk-ed-body';
    body.contentEditable = 'true';
    body.setAttribute('role', 'textbox');
    body.setAttribute('aria-multiline', 'true');
    body.innerHTML = sanitize(html) || '<p><br></p>';
    root.append(bar, body);
    host.append(root);

    let range = null;
    const selected = () => {
      const s = getSelection();
      return s.rangeCount && body.contains(s.getRangeAt(0).commonAncestorContainer) ? s.getRangeAt(0) : null;
    };
    const restore = () => {
      body.focus({ preventScroll: true });
      if (range) {
        const s = getSelection();
        s.removeAllRanges();
        s.addRange(range);
      }
    };
    const within = (tags) => {
      for (let n = range && range.commonAncestorContainer; n && n !== body; n = n.parentNode) {
        if (n.nodeType === 1 && tags.includes(n.tagName)) return n;
      }
      return null;
    };
    const changed = () => {
      if (!body.firstChild) body.innerHTML = '<p><br></p>';
      onChange();
      refresh();
    };
    const exec = (command, value) => {
      restore();
      document.execCommand('defaultParagraphSeparator', false, 'p');
      document.execCommand('styleWithCSS', false, false);
      document.execCommand(command, false, value);
      range = selected() || range;
      changed();
    };
    // Lists, tables and media cannot sit inside a paragraph, so the browser may nest them; tidy that up.
    const insertBlock = (markup) => exec('insertHTML', `${markup}<p><br></p>`);

    const heads = [['P', 'Paragraph'], ['H2', 'Heading 1'], ['H3', 'Heading 2'], ['H4', 'Heading 3']];
    const askUrl = (anchor, placeholder, value, onOk, onRemove) => {
      const pop = popup(anchor, '', (el) => {
        el.innerHTML = `<form><input type="text" placeholder="${placeholder}" aria-label="${placeholder}"><button class="ok" title="Save">${icons.ok}</button><button type="button" class="no" title="Cancel">${icons.no}</button></form>`;
        const input = el.querySelector('input');
        input.value = value;
        el.querySelector('form').onsubmit = (e) => {
          e.preventDefault();
          if (onOk(input.value.trim()) === false) {
            input.style.borderColor = '#db3700';
            input.focus();
          } else {
            closePopup();
          }
        };
        el.querySelector('.no').onclick = () => closePopup();
        if (onRemove) {
          const b = document.createElement('button');
          b.type = 'button';
          b.title = 'Unlink';
          b.innerHTML = icons.unlink;
          b.onclick = () => { closePopup(); onRemove(); };
          el.querySelector('form').append(b);
        }
      });
      pop.querySelector('input').focus();
    };

    const tools = {
      bold: { tip: 'Bold', run: () => exec('bold'), on: () => document.queryCommandState('bold') },
      italic: { tip: 'Italic', run: () => exec('italic'), on: () => document.queryCommandState('italic') },
      link: {
        tip: 'Link',
        on: () => !!within(['A']),
        run: (btn) => {
          const current = within(['A']);
          if (current) {
            range = document.createRange();
            range.selectNodeContents(current);
          }
          askUrl(btn, 'Link URL', current ? current.getAttribute('href') : '', (v) => {
            if (!v) return false;
            const url = /^[a-z]+:/i.test(v) ? v : `https://${v}`;
            if (!safe.href(url)) return false;
            if (!range || range.collapsed) exec('insertHTML', `<a href="${escapeHtml(url)}">${escapeHtml(v)}</a>`);
            else exec('createLink', url);
            return true;
          }, current ? () => exec('unlink') : null);
        },
      },
      ul: { tip: 'Bulleted List', run: () => exec('insertUnorderedList'), on: () => document.queryCommandState('insertUnorderedList') },
      ol: { tip: 'Numbered List', run: () => exec('insertOrderedList'), on: () => document.queryCommandState('insertOrderedList') },
      outdent: { tip: 'Decrease indent', run: () => exec('outdent'), enabled: () => !!within(['LI']) },
      indent: { tip: 'Increase indent', run: () => exec('indent'), enabled: () => !!within(['LI']) },
      image: {
        tip: 'Insert image',
        run: () => pick(640, 120000).then((f) => {
          if (f) insertBlock(`<p><img src="data:${f.type};base64,${f.data}" alt=""></p>`);
        }).catch(() => {}),
      },
      quote: {
        tip: 'Block quote',
        on: () => !!within(['BLOCKQUOTE']),
        run: () => exec('formatBlock', within(['BLOCKQUOTE']) ? 'p' : 'blockquote'),
      },
      table: {
        tip: 'Insert table',
        drop: true,
        run: (btn) => popup(btn, '', (el) => {
          el.innerHTML = `<div class="sk-ed-grid">${'<i></i>'.repeat(100)}</div><div class="sk-ed-size">0 × 0</div>`;
          const cells = [...el.querySelectorAll('i')];
          const size = (cell) => [Math.floor(cells.indexOf(cell) / 10) + 1, (cells.indexOf(cell) % 10) + 1];
          el.firstChild.onmouseover = (e) => {
            if (e.target.tagName !== 'I') return;
            const [r, c] = size(e.target);
            cells.forEach((x, i) => x.classList.toggle('on', Math.floor(i / 10) < r && i % 10 < c));
            el.lastChild.textContent = `${r} × ${c}`;
          };
          el.firstChild.onclick = (e) => {
            if (e.target.tagName !== 'I') return;
            const [r, c] = size(e.target);
            closePopup();
            insertBlock(`<table><tbody>${`<tr>${'<td><br></td>'.repeat(c)}</tr>`.repeat(r)}</tbody></table>`);
          };
        }),
      },
      media: {
        tip: 'Insert media',
        drop: true,
        run: (btn) => askUrl(btn, 'YouTube video URL', '', (v) => {
          const id = youtubeId(v);
          if (!id) return false;
          insertBlock(`<iframe src="https://www.youtube-nocookie.com/embed/${id}"></iframe>`);
          return true;
        }),
      },
      undo: { tip: 'Undo', run: () => exec('undo'), enabled: () => document.queryCommandEnabled('undo') },
      redo: { tip: 'Redo', run: () => exec('redo'), enabled: () => document.queryCommandEnabled('redo') },
    };
    const extra = ['image', 'quote', 'table', 'media', 'undo', 'redo'];

    const buttons = new Map();
    const button = (name) => {
      const t = tools[name];
      const b = document.createElement('button');
      b.type = 'button';
      b.title = t.tip;
      b.setAttribute('aria-label', t.tip);
      b.innerHTML = icons[name] + (t.drop ? chevron : '');
      if (t.drop) b.className = 'sk-ed-drop';
      b.onclick = () => t.run(b);
      buttons.set(name, b);
      return b;
    };
    const sep = () => Object.assign(document.createElement('span'), { className: 'sk-ed-sep' });

    const head = document.createElement('button');
    head.type = 'button';
    head.className = 'sk-ed-head';
    head.title = 'Heading';
    head.onclick = () => popup(head, 'menu', (el) => {
      for (const [tag, label] of heads) {
        const b = document.createElement('button');
        b.type = 'button';
        b.textContent = label;
        b.style.font = tag === 'P' ? '' : `600 ${{ H2: 19, H3: 16, H4: 14 }[tag]}px Helvetica,Arial,sans-serif`;
        b.onclick = () => { closePopup(); exec('formatBlock', tag.toLowerCase()); };
        el.append(b);
      }
    });

    let compact = null;
    const layout = () => {
      const next = root.clientWidth < 420 ? 2 : root.clientWidth < 600 ? 1 : 0;
      if (next === compact || !root.clientWidth) return;
      compact = next;
      closePopup();
      buttons.clear();
      const lists = ['ul', 'ol', 'outdent', 'indent'];
      bar.replaceChildren(head, sep(), ...['bold', 'italic', 'link'].map(button));
      if (compact < 2) bar.append(button('ul'), button('ol'), sep(), button('outdent'), button('indent'));
      if (compact) {
        const more = document.createElement('button');
        more.type = 'button';
        more.title = 'Show more items';
        more.innerHTML = icons.more;
        more.onclick = () => {
          popup(more, 'tools', (el) => el.append(...(compact > 1 ? [...lists, ...extra] : extra).map(button)));
          refresh();
        };
        bar.append(Object.assign(document.createElement('span'), { className: 'sk-ed-grow' }), sep(), more);
      } else {
        bar.append(sep(), ...extra.map(button));
      }
      refresh();
    };

    const refresh = () => {
      const active = !!range && (document.activeElement === body);
      const block = within(['H2', 'H3', 'H4']);
      head.innerHTML = `<span>${heads.find((h) => h[0] === (block ? block.tagName : 'P'))[1]}</span>${chevron}`;
      for (const [name, b] of buttons) {
        const t = tools[name];
        b.classList.toggle('on', active && !!t.on && t.on());
        if (t.enabled) b.disabled = !t.enabled();
      }
    };

    // Toolbar clicks must not take the selection away from the text.
    bar.addEventListener('mousedown', (e) => e.preventDefault());
    body.addEventListener('focus', () => root.classList.add('sk-ed-focus'));
    body.addEventListener('blur', () => { root.classList.remove('sk-ed-focus'); refresh(); });
    body.addEventListener('input', changed);
    body.addEventListener('paste', (e) => {
      e.preventDefault();
      const markup = e.clipboardData.getData('text/html');
      const text = e.clipboardData.getData('text/plain');
      range = selected() || range;
      if (markup) exec('insertHTML', sanitize(markup));
      else exec('insertText', text);
    });
    body.addEventListener('drop', (e) => e.preventDefault());
    const onSelection = () => {
      const r = selected();
      if (r) range = r.cloneRange();
      refresh();
    };
    document.addEventListener('selectionchange', onSelection);

    const observer = new ResizeObserver(() => {
      layout();
      onHeight(root.offsetHeight);
    });
    observer.observe(root);
    layout();
    refresh();
    document.execCommand('defaultParagraphSeparator', false, 'p');

    return {
      html: () => (body.innerText.trim() || body.querySelector('img,iframe,table') ? sanitize(body.innerHTML) : ''),
      text: () => body.innerText.split('\n').map((l) => l.replace(/\s+/g, ' ').trim()).filter(Boolean).join('\n'),
      dispose: () => {
        closePopup();
        observer.disconnect();
        document.removeEventListener('selectionchange', onSelection);
      },
    };
  }

  const toBase64 = (blob) => new Promise((resolve, reject) => {
    const r = new FileReader();
    r.onload = () => resolve(r.result.slice(r.result.indexOf(',') + 1));
    r.onerror = () => reject(r.error);
    r.readAsDataURL(blob);
  });

  /** Lets the user choose an image; anything over maxBytes is scaled down to a JPEG that fits. Null when cancelled. */
  function pick(maxWidth, maxBytes) {
    return new Promise((resolve, reject) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = 'image/jpeg,image/png,image/gif,image/webp';
      input.oncancel = () => resolve(null);
      input.onchange = async () => {
        const file = input.files[0];
        if (!file) return resolve(null);
        try {
          if (!/^image\/(jpeg|png|gif|webp)$/.test(file.type)) throw new Error('Choose a JPG, PNG, GIF or WEBP image');
          let blob = file;
          if (file.size > maxBytes) {
            const bitmap = await createImageBitmap(file);
            const canvas = document.createElement('canvas');
            for (let width = Math.min(maxWidth, bitmap.width), q = 0.88; ; width *= 0.85, q = Math.max(0.6, q - 0.07)) {
              canvas.width = Math.round(width);
              canvas.height = Math.max(1, Math.round((bitmap.height * width) / bitmap.width));
              const ctx = canvas.getContext('2d');
              ctx.fillStyle = '#fff';
              ctx.fillRect(0, 0, canvas.width, canvas.height);
              ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
              blob = await new Promise((done) => canvas.toBlob(done, 'image/jpeg', q));
              if (blob.size <= maxBytes || width < 200) break;
            }
          }
          resolve({ name: file.name, type: blob.type, data: await toBase64(blob) });
        } catch (e) {
          reject(e instanceof DOMException ? new Error('This image could not be read') : e);
        }
      };
      input.click();
    });
  }

  window.skAdmin = { createEditor, pick };
})();
