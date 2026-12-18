import { useEffect, useRef, useState } from 'react';

/**
 * All of the landing page's scroll motion, in one place:
 * Lenis smooth scroll, the SplitText hero entrance, word-by-word manifesto,
 * the app window flattening in, the pinned spaces story, stacking day cards,
 * the sideways money rail, the velocity marquee, the giant closing line,
 * magnetic buttons and the hero scene's scroll progress.
 *
 * gsap, ScrollTrigger, SplitText and Lenis load only here, and only when motion is on.
 * Everything is reverted on unmount (for example, after signing in).
 * Returns `ready` once the libraries are in.
 */
export function useLandingMotion(
  rootRef,
  { moving, intro, progressRef, look },
) {
  const libs = useRef(null);
  const [ready, setReady] = useState(false);

  // 0. With motion off the nav still turns solid past the hero, using a plain listener.
  useEffect(() => {
    if (moving) return undefined;
    const nav = rootRef.current?.querySelector('.l-nav');
    if (!nav) return undefined;
    const update = () => nav.classList.toggle('is-solid', window.scrollY > 80);
    update();
    window.addEventListener('scroll', update, { passive: true });
    return () => {
      window.removeEventListener('scroll', update);
      nav.classList.remove('is-solid');
    };
  }, [moving, rootRef]);

  // 1. Load the libraries, start Lenis and wire the scroll scenes.
  useEffect(() => {
    if (!moving || typeof window.matchMedia !== 'function') return undefined;
    const host = rootRef.current;
    let cancelled = false;
    let context = null;
    let lenis = null;
    let tick = null;
    const undo = [];

    Promise.all([
      import('gsap'),
      import('gsap/ScrollTrigger'),
      import('gsap/SplitText'),
      import('lenis'),
    ])
      .then(([gsapModule, triggerModule, splitModule, lenisModule]) => {
        if (cancelled || !rootRef.current) return;
        const gsap = gsapModule.gsap ?? gsapModule.default;
        const { ScrollTrigger } = triggerModule;
        const { SplitText } = splitModule;
        const Lenis = lenisModule.default;
        gsap.registerPlugin(ScrollTrigger, SplitText);
        const root = rootRef.current;

        lenis = new Lenis({ lerp: 0.11, wheelMultiplier: 0.95 });
        lenis.on('scroll', ScrollTrigger.update);
        tick = (time) => lenis.raf(time * 1000);
        gsap.ticker.add(tick);
        gsap.ticker.lagSmoothing(0);
        root.dataset.lenis = 'on';

        // In-page links glide instead of jumping.
        const onClick = (event) => {
          const link = event.target.closest?.('a[href^="#"]');
          if (!link) return;
          const target = root.querySelector(link.getAttribute('href'));
          if (!target) return;
          event.preventDefault();
          lenis.scrollTo(target, { offset: -20, duration: 1.4 });
        };
        root.addEventListener('click', onClick);
        undo.push(() => root.removeEventListener('click', onClick));

        context = gsap.context(() => {
          scenes({
            gsap,
            ScrollTrigger,
            SplitText,
            root,
            lenis,
            progressRef,
            undo,
          });
        }, root);

        libs.current = { gsap, SplitText, ScrollTrigger, lenis };
        setReady(true);
      })
      .catch(() => {
        // No motion libraries: the page is complete without them.
        if (rootRef.current) rootRef.current.dataset.intro = 'done';
      });

    return () => {
      cancelled = true;
      undo.forEach((run) => run());
      context?.revert();
      if (tick && libs.current) libs.current.gsap.ticker.remove(tick);
      lenis?.destroy();
      if (host) delete host.dataset.lenis;
      libs.current = null;
      setReady(false);
    };
  }, [moving, rootRef, progressRef]);

  // 2. The hero enters once, after the preloader lifts.
  useEffect(() => {
    const root = rootRef.current;
    if (!root) return undefined;
    if (!moving) {
      root.dataset.intro = 'done';
      return undefined;
    }
    if (!intro || !ready || !libs.current) return undefined;
    const { gsap, SplitText } = libs.current;
    const context = gsap.context(() => {
      const title = root.querySelector('.hero-title');
      const split = new SplitText(title, {
        type: 'lines,chars',
        mask: 'lines',
        linesClass: 'ht-line',
        charsClass: 'ht-char',
        aria: 'auto',
      });
      root.dataset.intro = 'done';
      const timeline = gsap.timeline({ defaults: { ease: 'expo.out' } });
      timeline
        .from(split.chars, {
          yPercent: 115,
          rotate: 8,
          duration: 1.3,
          stagger: { each: 0.028, from: 'start' },
        })
        .from(
          root.querySelectorAll('[data-hero-in]'),
          { y: 28, opacity: 0, duration: 1.1, stagger: 0.08 },
          0.45,
        )
        .from(
          root.querySelectorAll('.l-nav > *'),
          { y: -16, opacity: 0, duration: 0.9, stagger: 0.06 },
          0.3,
        );
    }, root);
    return () => context.revert();
  }, [intro, ready, moving, rootRef]);

  // 3. A new look brings new fonts and line widths: measure the pinned scenes again.
  useEffect(() => {
    if (!ready || !libs.current) return undefined;
    const { ScrollTrigger } = libs.current;
    const frame = requestAnimationFrame(() => ScrollTrigger.refresh());
    document.fonts?.ready.then(() => libs.current && ScrollTrigger.refresh());
    return () => cancelAnimationFrame(frame);
  }, [look, ready]);

  return ready;
}

/** The scroll scenes. Runs inside a gsap.context, so revert() undoes all of it. */
function scenes({
  gsap,
  ScrollTrigger,
  SplitText,
  root,
  lenis,
  progressRef,
  undo,
}) {
  const wide = window.matchMedia('(min-width: 900px)').matches;
  const fine = window.matchMedia('(pointer: fine)').matches;

  // Hero: the scene sinks back and the type drifts up as you leave.
  ScrollTrigger.create({
    trigger: root.querySelector('.hero'),
    start: 'top top',
    end: 'bottom top',
    onUpdate: (self) => {
      if (progressRef) progressRef.current = self.progress;
    },
  });
  gsap.to(root.querySelector('.hero-type'), {
    yPercent: -18,
    opacity: 0.15,
    ease: 'none',
    scrollTrigger: {
      trigger: root.querySelector('.hero'),
      start: 'top top',
      end: 'bottom top',
      scrub: true,
    },
  });

  // Nav: solid once you leave the hero.
  ScrollTrigger.create({
    start: 80,
    end: 'max',
    onToggle: (self) =>
      root.querySelector('.l-nav')?.classList.toggle('is-solid', self.isActive),
  });

  // Manifesto: words light up one by one.
  const manifesto = root.querySelector('.manifesto-text');
  if (manifesto) {
    const words = new SplitText(manifesto, { type: 'words', wordsClass: 'mw' });
    gsap.fromTo(
      words.words,
      { opacity: 0.14 },
      {
        opacity: 1,
        stagger: 0.1,
        ease: 'none',
        scrollTrigger: {
          trigger: manifesto,
          start: 'top 78%',
          end: 'bottom 42%',
          scrub: 0.6,
        },
      },
    );
  }

  // The live app window tips up flat as it arrives.
  const stage = root.querySelector('.product-stage');
  if (stage) {
    gsap.fromTo(
      stage,
      { rotateX: 26, scale: 0.86, yPercent: 6 },
      {
        rotateX: 0,
        scale: 1,
        yPercent: 0,
        ease: 'none',
        scrollTrigger: {
          trigger: root.querySelector('.product'),
          start: 'top 85%',
          end: 'top 10%',
          scrub: 0.8,
        },
      },
    );
  }

  // Spaces: pinned, five chapters scrubbed in the one window.
  const spaces = root.querySelector('.spaces');
  if (spaces && wide) {
    spaces.classList.add('is-pinned');
    undo.push(() => spaces.classList.remove('is-pinned'));
    const chapters = [...spaces.querySelectorAll('.chapter')];
    const rail = [...spaces.querySelectorAll('.spaces-rail li')];
    const setActive = (index) => {
      rail.forEach((item, at) => item.classList.toggle('is-on', at === index));
      spaces.dataset.space = chapters[index]?.dataset.space ?? 'today';
    };
    setActive(0);
    gsap.set(chapters.slice(1), { autoAlpha: 0 });
    const timeline = gsap.timeline({
      defaults: { ease: 'power2.inOut' },
      scrollTrigger: {
        trigger: spaces,
        start: 'top top',
        end: () => `+=${window.innerHeight * (chapters.length - 0.4)}`,
        pin: spaces.querySelector('.spaces-stage'),
        scrub: 0.7,
        onUpdate: (self) =>
          setActive(
            Math.min(
              chapters.length - 1,
              Math.floor(self.progress * chapters.length * 0.999 + 0.12),
            ),
          ),
      },
    });
    chapters.forEach((chapter, index) => {
      if (!index) return;
      const previous = chapters[index - 1];
      timeline
        .to(
          previous.querySelector('.chapter-copy'),
          { yPercent: -30, autoAlpha: 0, duration: 0.5 },
          index,
        )
        .to(
          previous.querySelector('.chapter-card'),
          {
            yPercent: -16,
            scale: 0.92,
            rotateX: 14,
            autoAlpha: 0,
            duration: 0.5,
          },
          index,
        )
        .set(chapter, { autoAlpha: 1 }, index + 0.2)
        .from(
          chapter.querySelector('.chapter-copy'),
          { yPercent: 40, autoAlpha: 0, duration: 0.5 },
          index + 0.2,
        )
        .from(
          chapter.querySelector('.chapter-card'),
          {
            yPercent: 28,
            scale: 0.94,
            rotateX: -12,
            autoAlpha: 0,
            duration: 0.55,
          },
          index + 0.2,
        );
    });
    timeline.to({}, { duration: 0.4 });
  }

  // A day: each card settles back and dims as the next one stacks on top.
  const cards = [...root.querySelectorAll('.day-card')];
  cards.forEach((card, index) => {
    const next = cards[index + 1];
    if (!next) return;
    gsap.to(card.querySelector('.day-card-in'), {
      scale: 0.92 + index * 0.015,
      filter: 'brightness(0.72)',
      ease: 'none',
      scrollTrigger: {
        trigger: next,
        start: 'top 70%',
        end: 'top 20%',
        scrub: true,
      },
    });
  });

  // Money: the rail slides sideways while the section is pinned.
  const rail = root.querySelector('.money-track');
  if (rail && wide) {
    const section = root.querySelector('.money');
    section.classList.add('is-sideways');
    undo.push(() => section.classList.remove('is-sideways'));
    const distance = () => rail.scrollWidth - window.innerWidth + 48;
    gsap.to(rail, {
      x: () => -distance(),
      ease: 'none',
      scrollTrigger: {
        trigger: section,
        start: 'top top',
        end: () => `+=${distance()}`,
        pin: true,
        scrub: 0.6,
        invalidateOnRefresh: true,
      },
    });
  }

  // Marquee: always moving; scrolling speeds it up and skews it.
  const rows = [...root.querySelectorAll('.marquee-row')];
  if (rows.length) {
    const state = rows.map((row, index) => ({
      row,
      x: 0,
      dir: index % 2 ? 1 : -1,
      width: row.scrollWidth / 2,
    }));
    let skew = 0;
    const marquee = root.querySelector('.marquee');
    const loop = (_, delta) => {
      if (marquee?.dataset.paused === 'yes') return;
      const velocity = lenis.velocity || 0;
      skew += (Math.max(-10, Math.min(10, velocity * -0.45)) - skew) * 0.12;
      const boost = 1 + Math.min(6, Math.abs(velocity) * 0.25);
      state.forEach((item) => {
        item.width = item.row.scrollWidth / 2 || item.width;
        item.x += item.dir * 0.045 * delta * boost;
        if (item.x <= -item.width) item.x += item.width;
        if (item.x > 0) item.x -= item.width;
        item.row.style.transform = `translate3d(${item.x}px,0,0) skewX(${skew}deg)`;
      });
    };
    gsap.ticker.add(loop);
    undo.push(() => {
      gsap.ticker.remove(loop);
      rows.forEach((row) => (row.style.transform = ''));
    });
  }

  // The closing line grows to fill the screen, word by word.
  const giant = root.querySelector('.giant-line');
  if (giant) {
    const words = new SplitText(giant, { type: 'words', wordsClass: 'gw' });
    gsap.fromTo(
      words.words,
      { yPercent: 60, opacity: 0.1, scale: 0.86 },
      {
        yPercent: 0,
        opacity: 1,
        scale: 1,
        stagger: 0.12,
        ease: 'power3.out',
        scrollTrigger: {
          trigger: giant,
          start: 'top 92%',
          end: 'bottom 55%',
          scrub: 0.8,
        },
      },
    );
  }

  // Magnetic buttons (mouse and pen only).
  if (fine) {
    root.querySelectorAll('[data-magnetic]').forEach((button) => {
      const toX = gsap.quickTo(button, 'x', {
        duration: 0.5,
        ease: 'power3.out',
      });
      const toY = gsap.quickTo(button, 'y', {
        duration: 0.5,
        ease: 'power3.out',
      });
      const move = (event) => {
        const rect = button.getBoundingClientRect();
        toX((event.clientX - rect.left - rect.width / 2) * 0.35);
        toY((event.clientY - rect.top - rect.height / 2) * 0.45);
      };
      const leave = () => {
        toX(0);
        toY(0);
      };
      button.addEventListener('pointermove', move);
      button.addEventListener('pointerleave', leave);
      undo.push(() => {
        button.removeEventListener('pointermove', move);
        button.removeEventListener('pointerleave', leave);
      });
    });
  }

  // Fonts change line widths: measure again once they are in.
  document.fonts?.ready.then(() => ScrollTrigger.refresh());
}
