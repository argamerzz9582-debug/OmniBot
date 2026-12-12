export interface ConversationNavigationHistory {
  keys: string[];
  index: number;
}

/**
 * Appends one visited conversation while preserving the normal back/forward
 * branch semantics. The navigation trail belongs to the current WebChat tab,
 * so it deliberately has no application-defined length cap.
 */
export function appendConversationNavigation(
  history: ConversationNavigationHistory,
  key: string,
): ConversationNavigationHistory {
  if (history.keys[history.index] === key) return history;

  const keys = [...history.keys.slice(0, history.index + 1), key];
  return {
    keys,
    index: keys.length - 1,
  };
}

/**
 * Decides whether a streaming update may follow the newest message.
 *
 * A reader who scrolled up must not be dragged back down by incoming tokens.
 * The 96 px slack absorbs small layout shifts (image decode, font swap) without
 * treating an intentional scroll as "still at the bottom".
 */
export function shouldFollowLatest(scroll: {
  scrollHeight: number;
  scrollTop: number;
  clientHeight: number;
}): boolean {
  const distance = scroll.scrollHeight - scroll.scrollTop - scroll.clientHeight;
  return distance < 96;
}
