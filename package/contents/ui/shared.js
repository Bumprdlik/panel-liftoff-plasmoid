// SPDX-License-Identifier: GPL-2.0-or-later
.pragma library

// All widgets of one desktop share this, so two panels do not ask the services twice

// Spreads the questions of different computers in time; 0 to 1
const jitter = Math.random();

// For each kind of rocket: { time, fullTime, flights }
const launches = { nextTry: 0, answers: {} };
const orbit = { nextTry: 0, time: 0, text: "" };
