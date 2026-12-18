import { Children, Fragment, isValidElement, useEffect, useState } from 'react';

// Ids of reveals that have already played this visit (each plays once).
const played = new Set();
/** Test helper: let every reveal play again. */
export function resetWordReveals() {
  played.clear();
}

/**
 * Splits text children into words that rise and un-blur one after another
 * (CSS in motion.css). Strings are split on spaces; elements such as <em> move as
 * one word; <br> passes through. The words stay in the DOM as plain text, so the
 * accessible name is unchanged, and they are visible when motion is off.
 * Pass `once` with an id to play it only on the first show of this visit.
 */
export default function WordReveal({
  as: Tag = 'span',
  children,
  className = '',
  once,
  delay = 0,
  ...rest
}) {
  const [play] = useState(() => !once || !played.has(once));
  useEffect(() => {
    if (once) played.add(once);
  }, [once]);
  if (!play)
    return (
      <Tag className={className || undefined} {...rest}>
        {children}
      </Tag>
    );

  let index = 0;
  const word = (content, key) => (
    <span
      key={key}
      className="wr-word"
      style={{ '--wr-i': index++, '--wr-delay': `${delay}ms` }}
    >
      {content}
    </span>
  );
  const parts = [];
  Children.toArray(children).forEach((child, childIndex) => {
    if (typeof child === 'string' || typeof child === 'number') {
      String(child)
        .split(/(\s+)/)
        .forEach((token, tokenIndex) => {
          if (!token) return;
          const key = `${childIndex}-${tokenIndex}`;
          parts.push(
            /^\s+$/.test(token) ? (
              <Fragment key={key}> </Fragment>
            ) : (
              word(token, key)
            ),
          );
        });
    } else if (isValidElement(child) && child.type === 'br') {
      parts.push(child);
    } else {
      parts.push(word(child, `e-${childIndex}`));
    }
  });
  return (
    <Tag className={`word-reveal ${className}`.trim()} {...rest}>
      {parts}
    </Tag>
  );
}
