(() => {
  'use strict';
  const $ = (selector, root = document) => root.querySelector(selector);
  const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
  const lang = () => (document.documentElement.lang || 'es').slice(0, 2).toLowerCase();
  const words = {
    es: {
      open: 'Abrir grupos', close: 'Cerrar grupos', moreFilters: 'Más filtros',
      profiles: 'Perfiles', lists: 'Listas', anime: 'Animes',
      showProfiles: 'Mostrar ranking de perfiles', hideProfiles: 'Ocultar ranking de perfiles',
      more: 'Más opciones', searchFriend: 'Buscar amigo', viewProfile: 'Ver perfil',
      export: 'Exportar e importar', maintenance: 'Mantenimiento', danger: 'Acción destructiva',
      dangerHelp: 'Borra las puntuaciones guardadas en este navegador. Se pedirá confirmación.',
      requests: n => n === 1 ? 'Solicitudes: 1 pendiente' : `Solicitudes: ${n} pendientes`
    },
    en: {
      open: 'Expand groups', close: 'Collapse groups', moreFilters: 'More filters',
      profiles: 'Profiles', lists: 'Lists', anime: 'Anime',
      showProfiles: 'Show profile ranking', hideProfiles: 'Hide profile ranking',
      more: 'More options', searchFriend: 'Find friends', viewProfile: 'View profile',
      export: 'Export and import', maintenance: 'Maintenance', danger: 'Destructive action',
      dangerHelp: 'This removes scores saved in this browser. A confirmation is required.',
      requests: n => n === 1 ? 'Requests: 1 pending' : `Requests: ${n} pending`
    },
    pt: {
      open: 'Expandir grupos', close: 'Fechar grupos', moreFilters: 'Mais filtros',
      profiles: 'Perfis', lists: 'Listas', anime: 'Animes',
      showProfiles: 'Mostrar ranking de perfis', hideProfiles: 'Ocultar ranking de perfis',
      more: 'Mais opções', searchFriend: 'Buscar amigos', viewProfile: 'Ver perfil',
      export: 'Exportar e importar', maintenance: 'Manutenção', danger: 'Ação destrutiva',
      dangerHelp: 'Apaga as notas salvas neste navegador. Será pedida confirmação.',
      requests: n => n === 1 ? 'Solicitações: 1 pendente' : `Solicitações: ${n} pendentes`
    }
  };
  const t = key => (words[lang()] || words.es)[key];

  function setupRankingActions() {
    const expand = $('#expand'), reset = $('#reset'), controls = expand?.parentElement;
    if (controls && expand && reset && !$('.mr-ranking-secondary-actions', controls)) {
      const group = document.createElement('div');
      group.className = 'mr-ranking-secondary-actions';
      group.setAttribute('aria-label', 'Acciones secundarias del ranking');
      controls.insertBefore(group, expand);
      group.append(expand, reset);
    }
    const update = () => {
      if (!expand) return;
      const groups = $$('#groups details.group');
      const allOpen = groups.length > 0 && groups.every(item => item.open || item.hasAttribute('open'));
      expand.textContent = allOpen ? t('close') : t('open');
      expand.title = expand.textContent;
      expand.setAttribute('aria-label', expand.textContent);
      expand.setAttribute('aria-expanded', String(allOpen));
      if (reset) reset.setAttribute('aria-label', reset.textContent.trim());
    };
    if (expand && expand.dataset.mrLabelBound !== 'true') {
      expand.dataset.mrLabelBound = 'true';
      expand.addEventListener('click', () => setTimeout(update, 0));
    }
    const root = $('#groups');
    if (root && root.dataset.mrExpandObserver !== 'true') {
      root.dataset.mrExpandObserver = 'true';
      new MutationObserver(update).observe(root, {childList:true,subtree:true,attributes:true,attributeFilter:['open']});
    }
    window.mrUpdateRankingExpandLabel = update;
    update();
  }

  function makeFilterDisclosure(container, ids, clearButton, actionButton) {
    if (!container || container.querySelector('.mr-filter-disclosure')) return;
    const fields = ids.map(id => document.getElementById(id)?.closest('.filter-field')).filter(Boolean);
    if (!fields.length) return;
    const details = document.createElement('details');
    details.className = 'mr-filter-disclosure';
    const summary = document.createElement('summary');
    summary.textContent = t('moreFilters');
    details.append(summary, ...fields);
    if (clearButton) details.append(clearButton);
    container.append(details);
    const sync = () => { details.open = window.matchMedia('(min-width: 761px)').matches; };
    sync();
    window.addEventListener('resize', sync, {passive:true});
    if (actionButton) {
      const actionBar = document.createElement('div');
      actionBar.className = 'mr-random-primary';
      actionBar.append(actionButton);
      container.insertAdjacentElement('afterend', actionBar);
    }
  }

  function setupRatingFilters() {
    makeFilterDisclosure($('#newListView .filters'), ['genreFilter','yearFilter','quarterFilter'], $('#clearFilters'));
    makeFilterDisclosure($('#newRandomView .random-filters'), ['randomGenre','randomYear','randomQuarter'], null, $('#reroll'));
  }

  function setupGlobalNavigation() {
    const wrap = $('.global-panel-wrap');
    if (!wrap) return;
    let nav = $('.mr-global-tabs', wrap);
    if (!nav) {
      nav = document.createElement('div');
      nav.className = 'mr-global-tabs';
      nav.setAttribute('role', 'tablist');
      nav.setAttribute('aria-label', 'Secciones de Global');
      nav.innerHTML = '<button type="button" role="tab" data-mr-global-tab="profiles"></button><button type="button" role="tab" data-mr-global-tab="lists"></button><button type="button" role="tab" data-mr-global-tab="anime"></button>';
      wrap.prepend(nav);
    }
    const profileTools = $('.global-podium-toolbar', wrap);
    const podium = $('#socialGlobalPodium');
    const listCard = $('#socialGlobalListsCard');
    const animeCard = $('#socialGlobalRankingCard');
    const reviewsCard = $('#socialReviewsCard');
    const tabPanels = {profiles:podium,lists:listCard,anime:animeCard};
    Object.entries(tabPanels).forEach(([view,panel]) => {
      if (panel) { panel.setAttribute('role','tabpanel'); panel.tabIndex = 0; }
      const tab = $(`[data-mr-global-tab="${view}"]`, nav);
      if (tab && panel?.id) tab.setAttribute('aria-controls', panel.id);
    });
    const allowed = ['profiles','lists','anime'];
    let current = 'profiles';
    try { const saved = localStorage.getItem('miranking-global-tab-v1'); if (allowed.includes(saved)) current = saved; } catch (_) {}
    const apply = (view, persist = true) => {
      if (!allowed.includes(view)) return;
      current = view;
      $$('.mr-global-tabs [data-mr-global-tab]', wrap).forEach(button => {
        const tabView = button.getAttribute('data-mr-global-tab');
        const active = tabView === view;
        button.classList.toggle('active', active);
        button.setAttribute('aria-selected', String(active));
        button.tabIndex = active ? 0 : -1;
        button.textContent = t(tabView === 'profiles' ? 'profiles' : tabView === 'lists' ? 'lists' : 'anime');
      });
      if (profileTools) profileTools.hidden = view !== 'profiles';
      if (podium) podium.hidden = view !== 'profiles';
      if (listCard) listCard.hidden = view !== 'lists';
      if (animeCard) animeCard.hidden = view !== 'anime';
      if (reviewsCard) reviewsCard.hidden = view !== 'anime';
      if (persist) { try { localStorage.setItem('miranking-global-tab-v1', view); } catch (_) {} }
      updatePodiumLabel();
    };
    const updatePodiumLabel = () => {
      const button = $('#socialPodiumBtn');
      const podiumOpen = !!podium && !podium.hidden && podium.style.display !== 'none';
      if (!button) return;
      let label = $('.mr-podium-toggle-label', button);
      if (!label) { label = document.createElement('span'); label.className = 'mr-podium-toggle-label'; button.append(label); }
      label.textContent = podiumOpen ? t('hideProfiles') : t('showProfiles');
      button.setAttribute('aria-expanded', String(podiumOpen));
      button.setAttribute('aria-label', label.textContent);
      button.title = label.textContent;
    };
    nav.addEventListener('click', event => {
      const button = event.target.closest('[data-mr-global-tab]');
      if (button) apply(button.getAttribute('data-mr-global-tab'));
    });
    nav.addEventListener('keydown', event => {
      if (!['ArrowLeft','ArrowRight','Home','End'].includes(event.key)) return;
      event.preventDefault();
      const tabs = $$('[data-mr-global-tab]', nav);
      let index = tabs.indexOf(document.activeElement);
      index = event.key === 'Home' ? 0 : event.key === 'End' ? tabs.length - 1 : (index + (event.key === 'ArrowRight' ? 1 : -1) + tabs.length) % tabs.length;
      tabs[index]?.focus();
      apply(tabs[index]?.getAttribute('data-mr-global-tab'));
    });
    $('#socialPodiumBtn')?.addEventListener('click', () => setTimeout(updatePodiumLabel, 0));
    if (podium) new MutationObserver(updatePodiumLabel).observe(podium, {attributes:true,attributeFilter:['style','hidden']});
    $('#navMore')?.addEventListener('click', () => setTimeout(() => apply(current, false), 150));
    apply(current, false);
  }

  function setupFriendsActions() {
    const tools = $('.social-actions-tools');
    const blocked = $('#socialShowBlocked');
    if (tools && blocked && !blocked.closest('.mr-friends-secondary')) {
      const disclosure = document.createElement('details');
      disclosure.className = 'mr-friends-secondary';
      const summary = document.createElement('summary');
      summary.textContent = t('more');
      disclosure.append(summary, blocked);
      tools.append(disclosure);
    }
    const search = $('#socialOpenSearchModal');
    if (search) search.classList.add('mr-friends-search-primary');
    const requests = $('#socialShowRequests'), count = $('#socialRequestCount');
    const updateCount = () => {
      if (!requests || !count) return;
      const number = Number((count.textContent || '').match(/\d+/)?.[0] || 0);
      requests.setAttribute('aria-label', (words[lang()] || words.es).requests(number));
      count.classList.add('mr-request-count');
    };
    if (count) new MutationObserver(updateCount).observe(count, {childList:true,subtree:true,characterData:true});
    updateCount();
    const list = $('#socialFriendList');
    const addProfileActions = () => $$('.social-friend-card', list || document).forEach(card => {
      const main = $('.social-friend-main', card);
      if (!main || $('.mr-friend-view', main)) return;
      const button = document.createElement('button');
      button.type = 'button';
      button.className = 'mr-friend-view';
      button.textContent = t('viewProfile');
      button.setAttribute('aria-label', `${t('viewProfile')}: ${$('b', main)?.textContent?.trim() || ''}`);
      main.append(button);
    });
    if (list) {
      new MutationObserver(addProfileActions).observe(list, {childList:true,subtree:true});
      list.addEventListener('click', event => {
        const action = event.target.closest('.mr-friend-view');
        if (!action) return;
        event.stopPropagation();
        action.closest('.social-friend-card')?.click();
      });
      addProfileActions();
    }
  }

  function setupSettingsGroups() {
    const actions = $('.settings-actions', $('#morePanel'));
    if (!actions || actions.dataset.mrGrouped === 'true') return;
    const makeGroup = (key, ids) => {
      const group = document.createElement('section');
      group.className = `mr-settings-group mr-settings-${key}`;
      const heading = document.createElement('h4');
      heading.dataset.mrSettingsHeading = key;
      group.append(heading);
      ids.forEach(id => { const button = document.getElementById(id); if (button) group.append(button); });
      return group;
    };
    const exportGroup = makeGroup('export', ['exportTop10Image','exportTop50Pdf','exportBackup','importBackup']);
    const maintenanceGroup = makeGroup('maintenance', ['clearCoverCache','clearRandomHistory','resetPreferences']);
    const dangerGroup = makeGroup('danger', ['configStartZero']);
    const help = document.createElement('p');
    help.className = 'mr-settings-danger-help';
    help.dataset.mrSettingsDangerHelp = '';
    dangerGroup.insertBefore(help, $('#configStartZero', dangerGroup));
    const deleteInput = $('#backupFile', actions);
    actions.replaceChildren(exportGroup, maintenanceGroup, dangerGroup);
    if (deleteInput) actions.append(deleteInput);
    actions.dataset.mrGrouped = 'true';
  }

  function translateLocalUI() {
    const wordsForLang = words[lang()] || words.es;
    $$('.mr-filter-disclosure > summary').forEach(summary => { summary.textContent = wordsForLang.moreFilters; });
    const globalNav = $('.mr-global-tabs');
    if (globalNav) $$('.mr-global-tabs [data-mr-global-tab]').forEach(button => {
      const tabView = button.getAttribute('data-mr-global-tab');
      button.textContent = wordsForLang[tabView === 'profiles' ? 'profiles' : tabView === 'lists' ? 'lists' : 'anime'];
    });
    const more = $('.mr-friends-secondary > summary'); if (more) more.textContent = wordsForLang.more;
    $$('.mr-friend-view').forEach(button => {
      button.textContent = wordsForLang.viewProfile;
      button.setAttribute('aria-label', `${wordsForLang.viewProfile}: ${$('b', button.closest('.social-friend-main'))?.textContent?.trim() || ''}`);
    });
    const headings = {export:wordsForLang.export,maintenance:wordsForLang.maintenance,danger:wordsForLang.danger};
    Object.entries(headings).forEach(([key,value]) => { const heading = $(`[data-mr-settings-heading="${key}"]`); if (heading) heading.textContent = value; });
    const help = $('[data-mr-settings-danger-help]'); if (help) help.textContent = wordsForLang.dangerHelp;
    window.mrUpdateRankingExpandLabel?.();
    const count = $('#socialRequestCount'); if (count) $('#socialShowRequests')?.setAttribute('aria-label', wordsForLang.requests(Number((count.textContent || '').match(/\d+/)?.[0] || 0)));
    const podium = $('#socialGlobalPodium'), button = $('#socialPodiumBtn');
    if (podium && button) {
      const label = $('.mr-podium-toggle-label', button);
      if (label) label.textContent = !podium.hidden && podium.style.display !== 'none' ? wordsForLang.hideProfiles : wordsForLang.showProfiles;
      button.setAttribute('aria-label', label?.textContent || wordsForLang.showProfiles);
      button.title = button.getAttribute('aria-label');
    }
  }

  function init() {
    setupRankingActions();
    setupRatingFilters();
    setupGlobalNavigation();
    setupFriendsActions();
    setupSettingsGroups();
    translateLocalUI();
    new MutationObserver(translateLocalUI).observe(document.documentElement, {attributes:true,attributeFilter:['lang']});
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init, {once:true});
  else init();
})();
