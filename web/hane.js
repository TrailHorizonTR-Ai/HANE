// Hane web yardımcıları: dosya seçme, indirme ve telefonda fiş okuma (Tesseract.js, cihazda çalışır).
window.hane = {
  pickFile: function (accept) {
    return new Promise(function (resolve) {
      var i = document.createElement('input');
      i.type = 'file';
      i.accept = accept || '';
      i.style.position = 'fixed'; i.style.left = '-1000px';
      document.body.appendChild(i);
      var done = function (f) { resolve(f); setTimeout(function () { i.remove(); }, 0); };
      i.addEventListener('change', function () { done(i.files && i.files.length ? i.files[0] : null); });
      i.addEventListener('cancel', function () { done(null); });
      i.click();
    });
  },

  download: function (name, content, mime) {
    var blob = new Blob([content], { type: mime || 'application/octet-stream' });
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = name;
    document.body.appendChild(a);
    a.click();
    setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 1500);
  },

  _worker: null,
  _tess: async function () {
    if (!window.Tesseract) {
      await new Promise(function (ok, no) {
        var s = document.createElement('script');
        s.src = 'https://cdn.jsdelivr.net/npm/tesseract.js@6/dist/tesseract.min.js';
        s.onload = ok;
        s.onerror = function () { no(new Error('Okuma motoru indirilemedi; internet bağlantını kontrol et.')); };
        document.head.appendChild(s);
      });
    }
    if (!this._worker) {
      this._worker = await window.Tesseract.createWorker('tur');
      await this._worker.setParameters({ preserve_interword_spaces: '1' });
    }
    return this._worker;
  },

  // Fotoğrafı küçültür, döndürür, griye çevirip kontrastı artırır (termal fişler için).
  _canvas: function (bmp, rot) {
    var max = 2200, w = bmp.width, h = bmp.height;
    var s = Math.min(1, max / Math.max(w, h));
    w = Math.round(w * s); h = Math.round(h * s);
    var c = document.createElement('canvas');
    var straight = rot % 180 === 0;
    c.width = straight ? w : h; c.height = straight ? h : w;
    var x = c.getContext('2d', { willReadFrequently: true });
    x.translate(c.width / 2, c.height / 2);
    x.rotate(rot * Math.PI / 180);
    x.drawImage(bmp, -w / 2, -h / 2, w, h);
    x.setTransform(1, 0, 0, 1, 0, 0);
    var d = x.getImageData(0, 0, c.width, c.height), p = d.data, lo = 255, hi = 0, g, k;
    for (k = 0; k < p.length; k += 4) { g = 0.299 * p[k] + 0.587 * p[k + 1] + 0.114 * p[k + 2]; p[k] = g; if (g < lo) lo = g; if (g > hi) hi = g; }
    var span = Math.max(1, hi - lo);
    for (k = 0; k < p.length; k += 4) { g = (p[k] - lo) * 255 / span; g = g < 128 ? g * 0.75 : Math.min(255, g * 1.08); p[k] = p[k + 1] = p[k + 2] = g; }
    x.putImageData(d, 0, 0);
    return c;
  },

  ocr: async function (file, rots) {
    try {
      var w = await this._tess();
      var bmp = await createImageBitmap(file);
      var pages = [];
      var list = String(rots || '0').split(',');
      for (var n = 0; n < list.length; n++) {
        var r = parseInt(list[n], 10) || 0;
        var res = await w.recognize(this._canvas(bmp, r));
        pages.push({ rot: String(r), text: (res && res.data && res.data.text) || '' });
      }
      if (bmp.close) bmp.close();
      return JSON.stringify({ pages: pages });
    } catch (e) {
      return JSON.stringify({ error: String((e && e.message) || e) });
    }
  }
};
