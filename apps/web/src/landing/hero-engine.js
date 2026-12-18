/**
 * The landing hero scene: "the orbit of a day".
 * Five progress rings (one per space, in the space colours) fill up around a glowing core,
 * inside a slow spiral of light dust. On load the dust gathers out of a loose cloud into the
 * disc and the rings sweep to their fill. The pointer bends the dust a little; scrolling the
 * hero away tips the whole system flat and pulls the camera back.
 *
 * Its own chunk (three.js). Pixel ratio capped; fewer points on phones.
 */
import {
  AdditiveBlending,
  BufferAttribute,
  BufferGeometry,
  Color,
  Group,
  IcosahedronGeometry,
  Mesh,
  NormalBlending,
  PerspectiveCamera,
  PlaneGeometry,
  Points,
  Scene,
  ShaderMaterial,
  TorusGeometry,
  Vector2,
  WebGLRenderer,
} from 'three';

const RINGS = [
  { radius: 1.05, fill: 0.72, speed: 0.22, tilt: [0.08, 0.1] },
  { radius: 1.45, fill: 0.48, speed: -0.15, tilt: [-0.12, 0.05] },
  { radius: 1.85, fill: 0.86, speed: 0.11, tilt: [0.1, -0.14] },
  { radius: 2.25, fill: 0.6, speed: -0.08, tilt: [-0.06, 0.12] },
  { radius: 2.65, fill: 0.92, speed: 0.06, tilt: [0.14, 0.04] },
];
const OUTER = 3.6;

const ringVertex = /* glsl */ `
  varying float vAngle;
  varying vec3 vView;
  varying vec3 vNormal;
  void main() {
    vAngle = atan(position.y, position.x);
    vec4 mv = modelViewMatrix * vec4(position, 1.0);
    vView = normalize(-mv.xyz);
    vNormal = normalize(normalMatrix * normal);
    gl_Position = projectionMatrix * mv;
  }
`;
const ringFragment = /* glsl */ `
  uniform vec3 uColor;
  uniform float uFill;
  uniform float uAlpha;
  uniform float uHead;
  varying float vAngle;
  varying vec3 vView;
  varying vec3 vNormal;
  const float TAU = 6.28318530718;
  void main() {
    float a = vAngle < 0.0 ? vAngle + TAU : vAngle;
    float t = a / TAU;
    if (t > uFill) discard;
    float rim = pow(1.0 - abs(dot(vNormal, vView)), 1.4);
    // brighter towards the moving head of the arc
    float head = smoothstep(uFill - 0.18, uFill, t);
    vec3 col = uColor * (0.75 + rim * 0.6) + head * uHead * vec3(0.55);
    gl_FragColor = vec4(col, uAlpha * (0.55 + 0.45 * head + rim * 0.3));
  }
`;

const dustVertex = /* glsl */ `
  attribute vec3 aStart;
  attribute float aSeed;
  attribute float aMix;
  uniform float uTime;
  uniform float uGather;
  uniform float uSize;
  uniform vec2 uMouse;
  uniform float uPixel;
  varying float vMix;
  varying float vAlpha;
  void main() {
    // each point arrives a little after the last
    float d = clamp((uGather - aSeed * 0.45) / 0.55, 0.0, 1.0);
    d = 1.0 - pow(1.0 - d, 3.0);
    vec3 p = mix(aStart, position, d);
    // differential rotation: the inside turns faster
    float r = length(p.xy);
    float spin = uTime * (0.16 / (0.6 + r * 0.35));
    float s = sin(spin), c = cos(spin);
    p.xy = mat2(c, -s, s, c) * p.xy;
    p.z += sin(uTime * 0.6 + aSeed * 40.0) * 0.04;
    // the pointer pushes the dust aside, softly
    vec2 toMouse = p.xy - uMouse;
    float m = exp(-dot(toMouse, toMouse) * 1.4);
    p.xy += normalize(toMouse + 1e-4) * m * 0.35;
    vec4 mv = modelViewMatrix * vec4(p, 1.0);
    gl_Position = projectionMatrix * mv;
    float twinkle = 0.6 + 0.4 * sin(uTime * 2.0 + aSeed * 90.0);
    gl_PointSize = uSize * uPixel * (0.45 + aSeed) * (6.0 / -mv.z);
    vMix = aMix;
    vAlpha = twinkle * (0.35 + 0.65 * d) + m * 0.6;
  }
`;
const dustFragment = /* glsl */ `
  uniform vec3 uA;
  uniform vec3 uB;
  uniform vec3 uC;
  uniform float uOpacity;
  varying float vMix;
  varying float vAlpha;
  void main() {
    vec2 q = gl_PointCoord - 0.5;
    float d = length(q);
    if (d > 0.5) discard;
    float soft = smoothstep(0.5, 0.0, d);
    vec3 col = vMix < 0.5 ? mix(uA, uB, vMix * 2.0) : mix(uB, uC, vMix * 2.0 - 1.0);
    gl_FragColor = vec4(col, soft * soft * vAlpha * uOpacity);
  }
`;

const coreVertex = /* glsl */ `
  uniform float uTime;
  varying vec3 vNormal;
  varying vec3 vView;
  void main() {
    vec3 p = position;
    p += normal * (sin(p.y * 5.0 + uTime * 1.4) * 0.03 + sin(p.x * 6.0 - uTime) * 0.025);
    vec4 mv = modelViewMatrix * vec4(p, 1.0);
    vNormal = normalize(normalMatrix * normal);
    vView = normalize(-mv.xyz);
    gl_Position = projectionMatrix * mv;
  }
`;
const coreFragment = /* glsl */ `
  uniform vec3 uA;
  uniform vec3 uB;
  uniform float uLight;
  varying vec3 vNormal;
  varying vec3 vView;
  void main() {
    float rim = pow(1.0 - max(dot(vNormal, vView), 0.0), 2.0);
    vec3 col = mix(uA, uB, vNormal.y * 0.5 + 0.5);
    float alpha = mix(0.22, 1.0, rim);
    alpha = mix(alpha, alpha * 0.85 + 0.1, uLight);
    gl_FragColor = vec4(col * (0.5 + rim), alpha);
  }
`;

const glowVertex = /* glsl */ `
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`;
const glowFragment = /* glsl */ `
  uniform vec3 uColor;
  uniform float uOpacity;
  varying vec2 vUv;
  void main() {
    float d = length(vUv - 0.5) * 2.0;
    float g = pow(max(0.0, 1.0 - d), 2.6);
    gl_FragColor = vec4(uColor, g * uOpacity);
  }
`;

const easeOut = (t) => 1 - (1 - t) ** 4;

/**
 * @param {HTMLCanvasElement} canvas
 * @param {{ colors: string[], light: boolean, animate: boolean,
 *   anchor: (w:number,h:number) => {x:number,y:number,radius:number} }} options
 *   colors: [today, notes, workouts, routines, money] as CSS colours.
 */
export function createHeroScene(canvas, options) {
  const renderer = new WebGLRenderer({
    canvas,
    alpha: true,
    antialias: true,
    powerPreference: 'high-performance',
  });
  const pixel = Math.min(window.devicePixelRatio || 1, 1.75);
  renderer.setPixelRatio(pixel);
  renderer.setClearColor(0x000000, 0);

  const scene = new Scene();
  const camera = new PerspectiveCamera(34, 1, 0.1, 80);
  camera.position.set(0, 0, 11);

  const world = new Group(); // pointer lean
  const rig = new Group(); // placed by the layout
  const tilt = new Group(); // scroll tips this
  rig.add(tilt);
  world.add(rig);
  scene.add(world);

  const disposables = [];
  const track = (thing) => {
    disposables.push(thing);
    return thing;
  };

  // --- glow behind the core (a cheap bloom)
  const glowMaterial = track(
    new ShaderMaterial({
      vertexShader: glowVertex,
      fragmentShader: glowFragment,
      transparent: true,
      depthWrite: false,
      uniforms: { uColor: { value: new Color() }, uOpacity: { value: 0.5 } },
    }),
  );
  const glow = new Mesh(track(new PlaneGeometry(7.5, 7.5)), glowMaterial);
  rig.add(glow);

  // --- core
  const coreMaterial = track(
    new ShaderMaterial({
      vertexShader: coreVertex,
      fragmentShader: coreFragment,
      transparent: true,
      depthWrite: false,
      uniforms: {
        uTime: { value: 0 },
        uA: { value: new Color() },
        uB: { value: new Color() },
        uLight: { value: 0 },
      },
    }),
  );
  const core = new Mesh(track(new IcosahedronGeometry(0.55, 6)), coreMaterial);
  tilt.add(core);

  // --- rings
  const rings = RINGS.map((spec, index) => {
    const holder = new Group();
    holder.rotation.set(spec.tilt[0], spec.tilt[1], index * 1.1);
    const spin = new Group();
    holder.add(spin);
    const trackMaterial = track(
      new ShaderMaterial({
        vertexShader: ringVertex,
        fragmentShader: ringFragment,
        transparent: true,
        depthWrite: false,
        uniforms: {
          uColor: { value: new Color() },
          uFill: { value: 1 },
          uAlpha: { value: 0.16 },
          uHead: { value: 0 },
        },
      }),
    );
    spin.add(
      new Mesh(
        track(new TorusGeometry(spec.radius, 0.008, 6, 220)),
        trackMaterial,
      ),
    );
    const arcMaterial = track(
      new ShaderMaterial({
        vertexShader: ringVertex,
        fragmentShader: ringFragment,
        transparent: true,
        depthWrite: false,
        uniforms: {
          uColor: { value: new Color() },
          uFill: { value: 0 },
          uAlpha: { value: 1 },
          uHead: { value: 1 },
        },
      }),
    );
    spin.add(
      new Mesh(
        track(new TorusGeometry(spec.radius, 0.03, 10, 260)),
        arcMaterial,
      ),
    );
    tilt.add(holder);
    return { spec, holder, spin, trackMaterial, arcMaterial };
  });

  // --- dust: a spiral disc that gathers out of a loose cloud
  const small = window.innerWidth < 700;
  const COUNT = small ? 3200 : 8000;
  const positions = new Float32Array(COUNT * 3);
  const starts = new Float32Array(COUNT * 3);
  const seeds = new Float32Array(COUNT);
  const mixes = new Float32Array(COUNT);
  for (let i = 0; i < COUNT; i += 1) {
    const arm = i % 3;
    const t = Math.random() ** 0.7;
    const r = 0.7 + t * 3.4;
    const angle =
      arm * ((Math.PI * 2) / 3) + r * 1.15 + (Math.random() - 0.5) * 0.9;
    const spread = (Math.random() - 0.5) * 0.28 * (1 + r * 0.2);
    positions[i * 3] = Math.cos(angle) * r + spread;
    positions[i * 3 + 1] = Math.sin(angle) * r + spread;
    positions[i * 3 + 2] = (Math.random() - 0.5) * 0.22;
    const sr = 5 + Math.random() * 7;
    const st = Math.random() * Math.PI * 2;
    const sp = Math.acos(2 * Math.random() - 1);
    starts[i * 3] = sr * Math.sin(sp) * Math.cos(st);
    starts[i * 3 + 1] = sr * Math.sin(sp) * Math.sin(st);
    starts[i * 3 + 2] = sr * Math.cos(sp);
    seeds[i] = Math.random();
    mixes[i] = Math.min(1, t * 1.05 + (Math.random() - 0.5) * 0.2);
  }
  const dustGeometry = track(new BufferGeometry());
  dustGeometry.setAttribute('position', new BufferAttribute(positions, 3));
  dustGeometry.setAttribute('aStart', new BufferAttribute(starts, 3));
  dustGeometry.setAttribute('aSeed', new BufferAttribute(seeds, 1));
  dustGeometry.setAttribute('aMix', new BufferAttribute(mixes, 1));
  const dustMaterial = track(
    new ShaderMaterial({
      vertexShader: dustVertex,
      fragmentShader: dustFragment,
      transparent: true,
      depthWrite: false,
      uniforms: {
        uTime: { value: 0 },
        uGather: { value: options.animate ? 0 : 1 },
        uSize: { value: small ? 7 : 6 },
        uMouse: { value: new Vector2(99, 99) },
        uPixel: { value: pixel },
        uA: { value: new Color() },
        uB: { value: new Color() },
        uC: { value: new Color() },
        uOpacity: { value: 1 },
      },
    }),
  );
  const dust = new Points(dustGeometry, dustMaterial);
  dust.frustumCulled = false;
  tilt.add(dust);

  // --- colours
  function setColors(colors, light) {
    const list = colors.map((value) => new Color(value));
    const [a, b, c, d, e] = list;
    rings.forEach((ring, index) => {
      const color = list[index % list.length];
      ring.trackMaterial.uniforms.uColor.value.copy(color);
      ring.arcMaterial.uniforms.uColor.value.copy(color);
      ring.trackMaterial.uniforms.uAlpha.value = light ? 0.3 : 0.16;
      ring.arcMaterial.blending = light ? NormalBlending : AdditiveBlending;
      ring.arcMaterial.uniforms.uHead.value = light ? 0.2 : 1;
    });
    coreMaterial.uniforms.uA.value.copy(a);
    coreMaterial.uniforms.uB.value.copy(b);
    coreMaterial.uniforms.uLight.value = light ? 1 : 0;
    coreMaterial.blending = light ? NormalBlending : AdditiveBlending;
    glowMaterial.uniforms.uColor.value.copy(a);
    glowMaterial.uniforms.uOpacity.value = light ? 0.22 : 0.55;
    glowMaterial.blending = light ? NormalBlending : AdditiveBlending;
    dustMaterial.uniforms.uA.value.copy(a);
    dustMaterial.uniforms.uB.value.copy(e ?? b);
    dustMaterial.uniforms.uC.value.copy(light ? (c ?? b) : (d ?? c ?? b));
    dustMaterial.uniforms.uOpacity.value = light ? 0.75 : 1;
    dustMaterial.blending = light ? NormalBlending : AdditiveBlending;
    [
      glowMaterial,
      coreMaterial,
      dustMaterial,
      ...rings.map((r) => r.arcMaterial),
    ].forEach((m) => {
      m.needsUpdate = true;
    });
  }
  setColors(options.colors, options.light);

  // --- layout
  let width = 1;
  let height = 1;
  function place() {
    const { x, y, radius } = options.anchor(width, height);
    const viewHeight =
      2 * Math.tan((camera.fov * Math.PI) / 360) * camera.position.z;
    const viewWidth = viewHeight * camera.aspect;
    rig.position.set((x - 0.5) * viewWidth, (0.5 - y) * viewHeight, 0);
    rig.scale.setScalar(((radius / height) * viewHeight) / OUTER);
  }
  function resize() {
    const rect = canvas.getBoundingClientRect();
    width = Math.max(1, rect.width);
    height = Math.max(1, rect.height);
    renderer.setSize(width, height, false);
    camera.aspect = width / height;
    camera.updateProjectionMatrix();
    place();
    if (!running) renderOnce();
  }

  // --- pointer (eased), mapped onto the disc plane roughly
  const target = { x: 0, y: 0, active: false };
  const mouse = new Vector2(99, 99);
  function onPointer(event) {
    if (event.pointerType === 'touch') return;
    target.x = (event.clientX / window.innerWidth - 0.5) * 2;
    target.y = (event.clientY / window.innerHeight - 0.5) * 2;
    target.active = true;
  }
  window.addEventListener('pointermove', onPointer, { passive: true });

  // --- state
  let running = false;
  let frame = 0;
  let last = 0;
  let time = 0;
  let intro = options.animate ? 0 : 1;
  let progress = 0; // scroll, 0..1
  let shownProgress = 0;

  function step(dt) {
    time += dt;
    intro = Math.min(1, intro + dt / 2.6);
    const e = easeOut(intro);
    shownProgress += (progress - shownProgress) * Math.min(1, dt * 6);
    const p = shownProgress;

    dustMaterial.uniforms.uTime.value = time;
    dustMaterial.uniforms.uGather.value = Math.min(1, intro * 1.25);
    coreMaterial.uniforms.uTime.value = time;
    core.scale.setScalar(0.2 + 0.8 * easeOut(Math.min(1, intro * 1.6)));
    glow.scale.setScalar(0.4 + 0.6 * e + Math.sin(time * 1.2) * 0.03);

    rings.forEach((ring, index) => {
      const local = Math.min(
        1,
        Math.max(0, (intro - 0.18 - index * 0.07) / 0.6),
      );
      ring.arcMaterial.uniforms.uFill.value = ring.spec.fill * easeOut(local);
      ring.spin.rotation.z = time * ring.spec.speed;
      ring.holder.scale.setScalar(0.7 + 0.3 * easeOut(local));
      ring.holder.rotation.x =
        ring.spec.tilt[0] + Math.sin(time * 0.35 + index) * 0.05;
    });

    // tipped toward the viewer at rest, flat and further away as the hero scrolls off
    tilt.rotation.x = -0.95 + (1 - e) * -0.4 + p * 0.75;
    tilt.rotation.z = time * 0.02 + (1 - e) * 0.8;
    camera.position.z = 11 + (1 - e) * 5 + p * 4;
    camera.position.y = p * -1.2;
    camera.lookAt(0, 0, 0);
    camera.updateMatrixWorld();
    place();

    const k = Math.min(1, dt * 2.5);
    world.rotation.y += (target.x * 0.18 - world.rotation.y) * k;
    world.rotation.x += (target.y * 0.1 - world.rotation.x) * k;
    // the pointer in disc space (approximate; only used to bend the dust)
    if (target.active) {
      const scale = OUTER * 1.3;
      mouse.x += (target.x * scale - mouse.x) * k;
      mouse.y += (-target.y * scale * 0.6 - mouse.y) * k;
      dustMaterial.uniforms.uMouse.value.copy(mouse);
    }
  }
  function renderOnce() {
    renderer.render(scene, camera);
  }
  function loop(now) {
    const dt = last ? Math.min(0.05, (now - last) / 1000) : 0.016;
    last = now;
    step(dt);
    renderOnce();
    frame = requestAnimationFrame(loop);
  }
  function start() {
    if (running || !options.animate) return;
    running = true;
    last = 0;
    frame = requestAnimationFrame(loop);
  }
  function stop() {
    running = false;
    cancelAnimationFrame(frame);
  }

  const observer = new ResizeObserver(resize);
  observer.observe(canvas);
  resize();
  if (options.animate) start();
  else {
    step(0);
    renderOnce();
  }

  return {
    setColors(colors, light) {
      setColors(colors, light);
      if (!running) renderOnce();
    },
    setAnimate(animate) {
      options.animate = animate;
      if (animate) start();
      else {
        stop();
        intro = 1;
        step(0);
        renderOnce();
      }
    },
    setProgress(value) {
      progress = value;
    },
    pause: stop,
    resume: start,
    dispose() {
      stop();
      observer.disconnect();
      window.removeEventListener('pointermove', onPointer);
      disposables.forEach((thing) => thing.dispose());
      renderer.dispose();
    },
  };
}
