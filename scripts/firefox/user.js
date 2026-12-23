// Firefox preferences that Sync doesn't carry and that differ from the defaults.
// The Firefox bundle copies this into the default profile; Firefox applies it
// at every launch, so a pref edited in about:config reverts on restart.

// === DOWNLOADS ===
user_pref("browser.download.useDownloadDir", true);
user_pref("browser.download.always_ask_before_handling_new_types", false);
user_pref("browser.download.alwaysOpenPanel", false);
user_pref("browser.download.start_downloads_in_tmp_dir", false);
user_pref("browser.download.manager.addToRecentDocs", false);

// === PASSWORD MANAGER (off — ProtonPass) ===
user_pref("signon.rememberSignons", false);
user_pref("signon.autofillForms", false);
user_pref("signon.formlessCapture.enabled", false);

// === DNS ===
// DoH to Quad9 (no logging, malware blocking), certificate-checked. Mode 2 falls
// back to system DNS when DoH fails, so captive portals still work. This
// bypasses a Pi-hole for browsing.
user_pref("network.trr.mode", 2);
user_pref("network.trr.uri", "https://dns.quad9.net/dns-query");
user_pref("network.trr.custom_uri", "https://dns.quad9.net/dns-query");
user_pref("doh-rollout.disable-heuristics", true);

// === SEARCH ===
user_pref("browser.urlbar.placeholderName", "DuckDuckGo");
user_pref("browser.urlbar.placeholderName.private", "DuckDuckGo");
user_pref("browser.search.suggest.enabled", true);
user_pref("browser.urlbar.suggest.searches", true);
user_pref("browser.urlbar.showSearchTerms.enabled", false);
user_pref("browser.urlbar.suggest.quickactions", false);
user_pref("browser.urlbar.suggest.quicksuggest.nonsponsored", false);
user_pref("browser.urlbar.suggest.quicksuggest.sponsored", false);
user_pref("browser.urlbar.trending.featureGate", false);
user_pref("browser.search.separatePrivateDefault", false);

// === AI / ML (block everything) ===
user_pref("browser.ai.control.default", "blocked");
user_pref("browser.ai.control.linkPreviewKeyPoints", "blocked");
user_pref("browser.ai.control.pdfjsAltText", "blocked");
user_pref("browser.ai.control.sidebarChatbot", "blocked");
user_pref("browser.ai.control.smartTabGroups", "blocked");
user_pref("browser.ai.control.translations", "blocked");
user_pref("browser.ml.chat.enabled", false);
user_pref("browser.ml.chat.page", false);
user_pref("browser.ml.linkPreview.enabled", false);
user_pref("browser.ml.linkPreview.longPress", false);
user_pref("browser.tabs.groups.smart.enabled", false);
user_pref("browser.tabs.groups.smart.userEnabled", false);
user_pref("browser.translations.enable", false);
user_pref("extensions.ml.enabled", false);
user_pref("pdfjs.enableAltText", false);

// === TABS ===
user_pref("browser.tabs.loadInBackground", true);
user_pref("browser.tabs.crashReporting.sendReport", false);
user_pref("browser.tabs.searchclipboardfor.middleclick", false);

// === SIDEBAR ===
user_pref("sidebar.revamp", false);
user_pref("sidebar.verticalTabs", false);         // never default to vertical tabs

// === NEW TAB PAGE ===
user_pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
user_pref("browser.newtabpage.activity-stream.showWeather", false);
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredCheckboxes", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.newtabpage.activity-stream.topSitesRows", 2);
user_pref("browser.newtabpage.activity-stream.asrouter.userprefs.cfr.addons", false);
user_pref("browser.newtabpage.activity-stream.asrouter.userprefs.cfr.features", false);
user_pref("browser.newtabpage.activity-stream.default.sites", "");
user_pref("browser.newtabpage.activity-stream.newtabWallpapers.customWallpaper.theme", "dark");

// === APPEARANCE ===
user_pref("browser.theme.toolbar-theme", 0);

user_pref("layout.css.always_underline_links", true);
user_pref("layout.css.prefers-color-scheme.content-override", 0);
user_pref("widget.gtk.overlay-scrollbars.enabled", false);
user_pref("widget.non-native-theme.use-theme-accent", false);
user_pref("general.smoothScroll", true);

// === CONTENT BLOCKING (standard) ===
// Standard ETP still isolates cookies per site (Total Cookie Protection) and blocks
// social trackers, cryptominers and known fingerprinters. uBlock Origin (EasyPrivacy,
// uBO Privacy, AdGuard URL Tracking) already covers what Strict added on top.
// Strict mostly added site breakage: embed placeholders, canvas randomization,
// local-network prompts.
// Firefox resets every ETP sub-pref to match the category at startup, so don't
// set them individually here.
user_pref("browser.contentblocking.category", "standard");
user_pref("privacy.userContext.enabled", true);
user_pref("privacy.userContext.ui.enabled", true);
user_pref("privacy.spoof_english", 1);
user_pref("privacy.resistFingerprinting.block_mozAddonManager", false);
user_pref("privacy.resistFingerprinting.letterboxing", false);
user_pref("privacy.window.maxInnerWidth", 0);
user_pref("privacy.window.maxInnerHeight", 0);

// === DATA CLEARING ===
user_pref("privacy.sanitize.sanitizeOnShutdown", true);
user_pref("privacy.clearOnShutdown_v2.browsingHistoryAndDownloads", false);
user_pref("privacy.clearOnShutdown_v2.downloads", false);
user_pref("privacy.clearOnShutdown_v2.formdata", true);
user_pref("privacy.clearOnShutdown_v2.historyFormDataAndDownloads", false);
user_pref("privacy.clearHistory.browsingHistoryAndDownloads", false);
user_pref("privacy.clearHistory.cookiesAndStorage", false);
user_pref("privacy.clearHistory.formdata", true);
user_pref("privacy.clearHistory.historyFormDataAndDownloads", false);
user_pref("privacy.clearSiteData.cookiesAndStorage", false);
user_pref("privacy.clearSiteData.formdata", true);
user_pref("privacy.clearOnShutdown_v2.cookiesAndStorage", false);
user_pref("privacy.clearOnShutdown.cookies", false);
user_pref("privacy.clearOnShutdown.sessions", false);
user_pref("privacy.clearOnShutdown.offlineApps", false);

// === SECURITY ===
user_pref("dom.security.https_only_mode", true);
user_pref("dom.security.https_only_mode_send_http_background_request", false);
user_pref("browser.xul.error_pages.expert_bad_cert", true);
user_pref("network.IDN_show_punycode", true);
user_pref("network.auth.subresource-http-auth-allow", 1);
user_pref("security.OCSP.require", false);
user_pref("security.cert_pinning.enforcement_level", 2);
user_pref("security.csp.reporting.enabled", false);
user_pref("security.ssl.require_safe_negotiation", false);
user_pref("security.ssl.treat_unsafe_negotiation_as_broken", false);
user_pref("security.tls.enable_0rtt_data", false);
user_pref("pdfjs.enableScripting", true);   // fillable PDF forms can calculate/validate (sandboxed)
user_pref("network.file.disable_unc_paths", true);
user_pref("network.gio.supported-protocols", "");

// === NETWORK HARDENING ===
// No speculative-connect prefs: uBlock Origin's "Disable pre-fetching" (on by
// default) sets network.http.speculative-parallel-limit to 0 and overrides them.
user_pref("network.dns.disablePrefetch", true);
user_pref("network.dns.disablePrefetchFromHTTPS", true);
user_pref("network.http.referer.XOriginTrimmingPolicy", 2);
user_pref("network.predictor.enable-prefetch", false);
user_pref("network.predictor.enabled", false);
user_pref("network.prefetch-next", false);
user_pref("network.proxy.socks_remote_dns", true);
user_pref("network.captive-portal-service.enabled", true);
user_pref("network.connectivity-service.enabled", false);
user_pref("media.peerconnection.ice.default_address_only", true);
user_pref("media.peerconnection.ice.proxy_only_if_behind_proxy", true);
user_pref("browser.privatebrowsing.forceMediaMemoryCache", true);
user_pref("media.memory_cache_max_size", 65536);
user_pref("dom.disable_window_move_resize", true);

// === TELEMETRY (off) ===
user_pref("app.normandy.api_url", "");
user_pref("app.normandy.enabled", false);
user_pref("app.shield.optoutstudies.enabled", false);
user_pref("breakpad.reportURL", "");
user_pref("captivedetect.canonicalURL", "http://firefox-portal-detection.com/generate_204");  // Firefox default; keeps hotel/airport Wi-Fi login detection working
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("datareporting.usage.uploadEnabled", false);
user_pref("nimbus.rollouts.enabled", false);
user_pref("toolkit.coverage.endpoint.base", "");
user_pref("toolkit.coverage.opt-out", true);
user_pref("toolkit.telemetry.archive.enabled", false);
user_pref("toolkit.telemetry.bhrPing.enabled", false);
user_pref("toolkit.telemetry.coverage.opt-out", true);
user_pref("toolkit.telemetry.firstShutdownPing.enabled", false);
user_pref("toolkit.telemetry.newProfilePing.enabled", false);
user_pref("toolkit.telemetry.server", "data:,");
user_pref("toolkit.telemetry.shutdownPingSender.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("toolkit.telemetry.updatePing.enabled", false);
user_pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
user_pref("browser.newtabpage.activity-stream.telemetry", false);

// === MISC ===
user_pref("browser.aboutConfig.showWarning", false);
user_pref("browser.discovery.enabled", false);
user_pref("browser.formfill.enable", true);   // form/search history; wiped on shutdown (clearOnShutdown_v2.formdata)
user_pref("browser.link.open_newwindow.restriction", 0);
user_pref("browser.safebrowsing.downloads.remote.enabled", false);
user_pref("browser.shell.shortcutFavicons", false);
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.uitour.enabled", false);
user_pref("devtools.debugger.remote-enabled", false);
user_pref("extensions.enabledScopes", 5);
user_pref("extensions.formautofill.creditCards.enabled", false);
user_pref("extensions.getAddons.showPane", false);
user_pref("extensions.htmlaboutaddons.recommendations.enabled", false);
user_pref("extensions.postDownloadThirdPartyPrompt", false);
user_pref("geo.provider.ms-windows-location", false);
user_pref("geo.provider.use_corelocation", false);
user_pref("geo.provider.use_geoclue", false);
user_pref("layout.spellcheckDefault", 0);
user_pref("media.eme.enabled", true);
user_pref("media.webspeech.synth.dont_notify_on_error", true);
user_pref("permissions.manager.defaultsUrl", "");
user_pref("toolkit.winRegisterApplicationRestart", false);
