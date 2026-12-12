import assert from "node:assert/strict";
import test from "node:test";
import {
  appendConversationNavigation,
  shouldFollowLatest,
  type ConversationNavigationHistory,
} from "../src/conversationNavigation.ts";

test("conversation navigation retains every visited conversation in a tab", () => {
  let history: ConversationNavigationHistory = { keys: [], index: -1 };

  for (let index = 0; index < 80; index += 1) {
    history = appendConversationNavigation(history, `conversation-${index}`);
  }

  assert.equal(history.keys.length, 80);
  assert.equal(history.keys[0], "conversation-0");
  assert.equal(history.keys.at(-1), "conversation-79");
  assert.equal(history.index, 79);
});

test("a navigation branch removes only forward visits", () => {
  let history: ConversationNavigationHistory = { keys: [], index: -1 };
  for (const key of ["first", "second", "third"]) {
    history = appendConversationNavigation(history, key);
  }

  history = appendConversationNavigation({ ...history, index: 0 }, "replacement");

  assert.deepEqual(history, {
    keys: ["first", "replacement"],
    index: 1,
  });
});

test("streaming follows the newest message only while the reader is at the bottom", () => {
  assert.equal(shouldFollowLatest({ scrollHeight: 2000, scrollTop: 1500, clientHeight: 500 }), true);
  assert.equal(shouldFollowLatest({ scrollHeight: 2000, scrollTop: 1480, clientHeight: 500 }), true);
  assert.equal(shouldFollowLatest({ scrollHeight: 2000, scrollTop: 900, clientHeight: 500 }), false);
  assert.equal(shouldFollowLatest({ scrollHeight: 400, scrollTop: 0, clientHeight: 400 }), true);
});
