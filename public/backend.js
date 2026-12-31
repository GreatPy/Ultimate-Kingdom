/* Ultimate Kingdome — branchement du mode « 2 joueurs en ligne » sur Supabase.
   La clé est publique : la table n'est accessible que par les fonctions uk_* (voir supabase/schema.sql). */
(function () {
  "use strict";
  var c = window.UK_CONFIG || {};
  if (!c.url || !c.key || !window.supabase) { console.warn("Mode en ligne non configuré (config.js)"); return; }
  var sb = window.supabase.createClient(c.url, c.key, { auth: { persistSession: false, autoRefreshToken: false, storageKey: "uk-auth" } });
  function call(fn, args) {
    return sb.rpc(fn, args).then(function (r) { if (r.error) throw new Error(r.error.message); return r.data; });
  }
  window.UK_BACKEND = {
    create: function (state, owner) { return call("uk_create", { p_state: state, p_owner: owner }); },
    join: function (code) { return call("uk_join", { p_code: code }); },
    get: function (code, token, since) { return call("uk_get", { p_code: code, p_token: token, p_since: since }); },
    push: function (code, token, v, state, owner) { return call("uk_push", { p_code: code, p_token: token, p_v: v, p_state: state, p_owner: owner }); },
    /* Canal temps réel : il dit seulement « il y a du nouveau ». Sans lui, le jeu relit le serveur toutes les 2 secondes. */
    listen: function (code, onNews) {
      var live = false, ch = sb.channel("uk:" + code);
      ch.on("broadcast", { event: "news" }, onNews).subscribe(function (st) { live = st === "SUBSCRIBED"; if (live) onNews(); });
      return {
        live: function () { return live; },
        ping: function () { if (live) ch.send({ type: "broadcast", event: "news", payload: {} }); },
        stop: function () { sb.removeChannel(ch); }
      };
    }
  };
})();
