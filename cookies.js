(() => {
  'use strict';

  const STORAGE_KEY = 'miranking-cookie-consent-v1';
  const ADS_CLIENT_ID = 'ca-pub-5566935665697181';
  const $ = (id) => document.getElementById(id);
  let banner;
  let preferences;

  function readConsent() {
    try {
      const value = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
      return value && typeof value.optional === 'boolean' ? value : null;
    } catch (_) {
      return null;
    }
  }

  function saveConsent(optional) {
    const previous = readConsent();
    const value = { necessary: true, optional, savedAt: new Date().toISOString() };
    try { localStorage.setItem(STORAGE_KEY, JSON.stringify(value)); } catch (_) { /* La preferencia rige esta sesión. */ }
    banner.hidden = true;
    if (previous?.optional && !optional) {
      const note = document.createElement('p');
      note.className = 'mr-cookie-status';
      note.setAttribute('role', 'status');
      note.textContent = 'Guardamos tu preferencia. Recargá la página para detener los servicios opcionales que ya se habían iniciado.';
      document.body.appendChild(note);
      window.setTimeout(() => note.remove(), 9000);
    }
    if (optional) loadOptionalServices();
  }

  function addScript(id, src, attributes = {}) {
    if (document.getElementById(id)) return;
    const script = document.createElement('script');
    script.id = id;
    script.src = src;
    for (const [key, value] of Object.entries(attributes)) script.setAttribute(key, value);
    document.head.appendChild(script);
  }

  function loadOptionalServices() {
    const consent = readConsent();
    if (!consent?.optional) return;

    const analyticsId = String(window.MIRANKING_GA4_ID || '').trim();
    if (/^G-[A-Z0-9]+$/i.test(analyticsId)) {
      window.dataLayer = window.dataLayer || [];
      window.gtag = window.gtag || function () { window.dataLayer.push(arguments); };
      window.gtag('js', new Date());
      window.gtag('config', analyticsId, { anonymize_ip: true });
      addScript('miranking-google-analytics', `https://www.googletagmanager.com/gtag/js?id=${encodeURIComponent(analyticsId)}`, { async: '' });
    }

    addScript('miranking-google-ads', `https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${encodeURIComponent(ADS_CLIENT_ID)}`, { async: '', crossorigin: 'anonymous' });
  }

  function buildInterface() {
    if ($('mirankingCookieConsent')) return;

    banner = document.createElement('aside');
    banner.id = 'mirankingCookieConsent';
    banner.className = 'mr-cookie-banner';
    banner.setAttribute('aria-labelledby', 'mrCookieTitle');
    banner.setAttribute('aria-describedby', 'mrCookieDescription');
    banner.setAttribute('role', 'region');
    banner.hidden = true;
    banner.innerHTML = `
      <div class="mr-cookie-copy">
        <strong id="mrCookieTitle">Tu privacidad importa</strong>
        <p id="mrCookieDescription">Usamos almacenamiento necesario para que funcione MiRanking. Los anuncios y la analítica opcional solo se cargan si los aceptás. <a href="/privacidad.html">Leer la política de privacidad</a>.</p>
      </div>
      <div class="mr-cookie-actions">
        <button type="button" class="mr-cookie-secondary" id="mrCookieReject">Solo necesarias</button>
        <button type="button" class="mr-cookie-primary" id="mrCookieAccept">Aceptar opcionales</button>
      </div>`;

    preferences = document.createElement('button');
    preferences.id = 'mrCookiePreferences';
    preferences.className = 'mr-cookie-preferences';
    preferences.type = 'button';
    preferences.textContent = 'Cookies';
    preferences.setAttribute('aria-label', 'Cambiar preferencias de cookies');

    document.body.append(banner, preferences);
    $('mrCookieReject').addEventListener('click', () => saveConsent(false));
    $('mrCookieAccept').addEventListener('click', () => saveConsent(true));
    preferences.addEventListener('click', () => { banner.hidden = false; $('mrCookieAccept').focus(); });

    const consent = readConsent();
    if (consent) {
      if (consent.optional) loadOptionalServices();
    } else {
      banner.hidden = false;
    }
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', buildInterface, { once: true });
  else buildInterface();
})();
