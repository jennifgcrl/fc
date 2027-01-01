"use strict";

// Typing prefix + keyword (e.g. ",ej") expands immediately, like Alfred did.

const BUFFER_MAX = 64;

// Keys that move the cursor or leave the current text: forget what was typed
const RESET_KEYS = [
    "return", "padenter", "tab", "escape", "left", "right", "up", "down",
    "home", "end", "pageup", "pagedown", "forwarddelete",
];

const BUFFER_RESETTING_MODS = ["cmd", "ctrl", "alt"];

function createMatcher({ prefix, snippets }) {
    const entries = Object.entries(snippets).map(([keyword, text]) => ({
        trigger: prefix + keyword,
        text,
    }));
    let buffer = "";

    return {
        reset() {
            buffer = "";
        },
        backspace() {
            buffer = [...buffer].slice(0, -1).join("");
        },
        type(chars) {
            buffer = (buffer + chars).slice(-BUFFER_MAX);
            const match = entries.find(({ trigger }) => buffer.endsWith(trigger));
            if (match) {
                buffer = "";
            }
            return match;
        },
    };
}

function makeDeleteEvents(count) {
    return Array.from({ length: count }, () => [
        hs.eventtap.makeKeyEvent("delete", true, []),
        hs.eventtap.makeKeyEvent("delete", false, []),
    ]).flat().filter(Boolean);
}

function start(config) {
    const { keyDown, leftMouseDown, rightMouseDown } = hs.eventtap.eventTypes;
    const { consume, emit } = hs.eventtap;
    const deleteKeyCode = hs.keycodes.map["delete"];
    const resetKeyCodes = new Set(
        RESET_KEYS.map((name) => hs.keycodes.map[name]).filter((code) => code !== undefined)
    );
    const matcher = createMatcher(config);

    function shouldReset(e) {
        return e.code !== keyDown
            || BUFFER_RESETTING_MODS.some((mod) => e.flags.includes(mod))
            || resetKeyCodes.has(e.keyCode);
    }

    function handleEvent(e) {
        // Ignore synthetic events (e.g., our own keyStrokesAsync output)
        if (e.sourcePID !== 0) {
            return emit;
        }
        if (shouldReset(e)) {
            matcher.reset();
            return emit;
        }
        if (e.keyCode === deleteKeyCode) {
            matcher.backspace();
            return emit;
        }

        const chars = e.characters;
        const match = chars ? matcher.type(chars) : undefined;
        if (!match) {
            return emit;
        }

        hs.timer.doAfter(0, () => hs.eventtap.keyStrokesAsync(match.text));
        return [consume, makeDeleteEvents([...match.trigger].length - [...chars].length)];
    }

    hs.eventtap.addWatcher([keyDown, leftMouseDown, rightMouseDown], handleEvent, false).start();
}

module.exports = { start };
