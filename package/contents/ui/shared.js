// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// All widgets of one desktop share this, so two panels do not ask the services twice

// Spreads the questions of different computers in time; 0 to 1
const jitter = Math.random();

// The answer is { time, listTime, flights }
const launches = { nextTry: 0, answer: null };
const orbit = { nextTry: 0, time: 0, text: "" };
// { nextTry, time, list } of each channel that some widget wants
const videos = {};
// Latitude and longitude for the widgets that do not see the weather
const place = { text: "" };
