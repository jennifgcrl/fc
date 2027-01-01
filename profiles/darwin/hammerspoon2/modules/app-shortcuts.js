"use strict";

function findApp({ bundleID, name }) {
    return hs.application.matchingBundleID(bundleID)
        || (name ? hs.application.matchingName(name) : null);
}

function toggleApp(appConfig) {
    const app = findApp(appConfig);

    if (!app) {
        hs.application.launchOrFocus(appConfig.bundleID);
    } else if (!app.mainWindow) {
        if (appConfig.menuItem) {
            app.selectMenuItemByPath(appConfig.menuItem);
        } else {
            hs.application.launchOrFocus(appConfig.bundleID);
        }
    } else if (app.isActive) {
        app.hide();
    } else {
        app.activate(false);
    }
}

function start(groups) {
    for (const { mods, apps } of groups) {
        for (const [key, appConfig] of Object.entries(apps)) {
            hs.hotkey.bind(mods, key.toLowerCase(), () => toggleApp(appConfig), null, null);
        }
    }
}

module.exports = { start };
