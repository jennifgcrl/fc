"use strict";

const SYNCED_CONFIG_DIR = "~/Sync/Config/hammerspoon2";

const loadSynced = (name) => require(`${SYNCED_CONFIG_DIR}/${name}.js`);

const features = {
    autoscroll: () => require("./modules/autoscroll.js").start(),
    "app shortcuts": () => require("./modules/app-shortcuts.js").start(loadSynced("app-shortcuts")),
    snippets: () => require("./modules/snippets.js").start(loadSynced("snippets")),
};

for (const [name, start] of Object.entries(features)) {
    try {
        start();
    } catch (error) {
        console.error(`Failed to start ${name}: ${error.message}`);
    }
}
