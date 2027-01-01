"use strict";

// Ported from timginter @ GitHub

const DEFAULTS = {
    // ID of mouse wheel button (2 = middle)
    button: 2,
    // Note: Hammerspoon 2's scrollWheel() posts line-unit events (v1 used pixel-unit events),
    // so speed is scaled down and fractional lines are accumulated across ticks.
    speed: 0.03,
    squareAcceleration: true,
    reverseVertical: true,
    interval: 0.01,
    circleRadius: 10,
    deadZone: 5,
};

function createIndicator(center, radius) {
    const canvas = hs.canvas.create({
        x: center.x - radius,
        y: center.y - radius,
        w: radius * 2,
        h: radius * 2,
    });
    canvas.appendElements([
        {
            type: "circle",
            action: "stroke",
            center: { x: radius, y: radius },
            radius: radius - 0.5,
            strokeColor: { red: 0.3, green: 0.3, blue: 0.3, alpha: 1 },
            strokeWidth: 1,
        },
    ]);
    canvas.level("overlay");
    canvas.behavior("canJoinAllSpaces");
    canvas.show(0);
    return canvas;
}

function start(overrides = {}) {
    const options = { ...DEFAULTS, ...overrides };
    const { otherMouseDown, otherMouseUp, otherMouseDragged } = hs.eventtap.eventTypes;
    const { consume, emit } = hs.eventtap;

    let session = null;

    const exceeds = (from, to, distance) =>
        Math.abs(to.x - from.x) > distance || Math.abs(to.y - from.y) > distance;

    const within = (from, to, distance) =>
        Math.abs(to.x - from.x) < distance && Math.abs(to.y - from.y) < distance;

    function velocity(distance) {
        const scaled = distance * options.speed;
        return options.squareAcceleration ? scaled * Math.abs(scaled) : scaled;
    }

    function scroll({ origin, pointer, remainder }) {
        const deltaY = velocity(pointer.y - origin.y);
        remainder.x += velocity(pointer.x - origin.x);
        remainder.y += options.reverseVertical ? -deltaY : deltaY;

        const stepX = Math.trunc(remainder.x);
        const stepY = Math.trunc(remainder.y);
        remainder.x -= stepX;
        remainder.y -= stepY;

        if (stepX !== 0 || stepY !== 0) {
            hs.eventtap.scrollWheel(-stepX, stepY, origin.x, origin.y);
        }
    }

    function scheduleTick() {
        session.timer = hs.timer.doAfter(options.interval, tick);
    }

    function tick() {
        if (!session) {
            return;
        }
        const { origin, pointer } = session;
        if (!session.indicator && exceeds(origin, pointer, options.deadZone)) {
            session.indicator = createIndicator(origin, options.circleRadius);
        }
        if (exceeds(origin, pointer, options.circleRadius)) {
            scroll(session);
        }
        scheduleTick();
    }

    function beginSession() {
        endSession();
        const { x, y } = hs.mouse.absolutePosition();
        session = {
            origin: { x, y },
            pointer: { x, y },
            remainder: { x: 0, y: 0 },
            indicator: null,
            timer: null,
        };
        scheduleTick();
    }

    function endSession() {
        if (!session) {
            return;
        }
        session.indicator?.destroy(0);
        session.timer?.stop();
        session = null;
    }

    function passThroughClick({ x, y }) {
        downWatcher.stop();
        upWatcher.stop();
        hs.eventtap.middleClick(x, y);
        downWatcher.start();
        upWatcher.start();
    }

    const downWatcher = hs.eventtap.addWatcher([otherMouseDown], (e) => {
        if (e.buttonNumber !== options.button) {
            return emit;
        }
        beginSession();
        return consume;
    }, false);

    const upWatcher = hs.eventtap.addWatcher([otherMouseUp], (e) => {
        if (e.buttonNumber !== options.button) {
            return emit;
        }
        if (session && !session.indicator
            && within(session.origin, hs.mouse.absolutePosition(), options.deadZone)) {
            passThroughClick(e.location);
        }
        endSession();
        return consume;
    }, false);

    const dragWatcher = hs.eventtap.addWatcher([otherMouseDragged], (e) => {
        if (!session || e.buttonNumber !== options.button) {
            return emit;
        }
        const { x, y } = e.location;
        session.pointer = { x, y };
        return consume;
    }, false);

    downWatcher.start();
    upWatcher.start();
    dragWatcher.start();
}

module.exports = { start };
