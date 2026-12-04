/**
 * The 3D sign-in scene: three tilted "progress rings" (the app's ring motif), a bright
 * arc filling each ring, beads travelling around them, a soft glowing core and a little dust.
 * Loaded on demand (its own chunk). Cheap on phones: ~3k triangles, pixel ratio capped at 1.5.
 */
import {
  AdditiveBlending,
  BufferAttribute,
  BufferGeometry,
  Color,
  Group,
  IcosahedronGeometry,
  Mesh,
  MeshBasicMaterial,
  NormalBlending,
  PerspectiveCamera,
  Points,
  PointsMaterial,
  Scene,
  ShaderMaterial,
  SphereGeometry,
  TorusGeometry,
  WebGLRenderer,
} from 'three';

const RINGS = [
  { radius: 1.25, tilt: [1.2, 0.25, 0], speed: 0.16, fill: 0.67, key: 'a' },
  { radius: 1.75, tilt: [1.3, -0.4, 0.25], speed: -0.11, fill: 0.45, key: 'b' },
  { radius: 2.3, tilt: [1.12, 0.45, -0.15], speed: 0.07, fill: 0.82, key: 'c' },
];

const OUTER = RINGS[RINGS.length - 1].radius;

const coreVertex = /* glsl */ `
  varying vec3 vNormal;
  varying vec3 vView;
  uniform float uTime;
  void main() {
    vec3 p = position;
    float wobble = sin(p.y * 4.0 + uTime * 1.3) * 0.035 + sin(p.x * 5.0 - uTime) * 0.025;
    p += normal * wobble;
    vec4 mv = modelViewMatrix * vec4(p, 1.0);
    vNormal = normalize(normalMatrix * normal);
    vView = normalize(-mv.xyz);
    gl_Position = projectionMatrix * mv;
  }
`;
const coreFragment = /* glsl */ `
  varying vec3 vNormal;
  varying vec3 vView;
  uniform vec3 uA;
  uniform vec3 uB;
  uniform float uLight;
  void main() {
    float rim = pow(1.0 - max(dot(vNormal, vView), 0.0), 2.2);
    vec3 col = mix(uA, uB, vNormal.y * 0.5 + 0.5);
    float alpha = mix(0.18, 0.95, rim);
    // light backgrounds: keep the body visible but soft
    alpha = mix(alpha, alpha * 0.8 + 0.08, uLight);
    gl_FragColor = vec4(col * (0.55 + rim * 0.9), alpha);
  }
`;

/**
 * @param {HTMLCanvasElement} canvas
 * @param {{ colors: {a:string,b:string,c:string,fog:string}, light: boolean, animate: boolean, anchor: (width:number, height:number) => {x:number,y:number,radius:number} }} options
 */
export function createScene(canvas, options) {
  const renderer = new WebGLRenderer({
    canvas,
    alpha: true,
    antialias: true,
    powerPreference: 'low-power',
  });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
  renderer.setClearColor(0x000000, 0);

  const scene = new Scene();
  const camera = new PerspectiveCamera(38, 1, 0.1, 50);
  camera.position.set(0, 0, 8);

  const world = new Group(); // follows the pointer
  const rig = new Group(); // placed where the layout wants it
  world.add(rig);
  scene.add(world);

  const disposables = [];
  const track = (thing) => {
    disposables.push(thing);
    return thing;
  };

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
  const core = new Mesh(track(new IcosahedronGeometry(0.62, 5)), coreMaterial);
  rig.add(core);

  // --- rings, progress arcs and beads
  const rings = RINGS.map((spec) => {
    const holder = new Group();
    holder.rotation.set(...spec.tilt);
    const spin = new Group();
    holder.add(spin);

    const trackMaterial = track(
      new MeshBasicMaterial({
        transparent: true,
        opacity: 0.22,
        depthWrite: false,
      }),
    );
    spin.add(
      new Mesh(
        track(new TorusGeometry(spec.radius, 0.012, 6, 160)),
        trackMaterial,
      ),
    );

    const arcMaterial = track(
      new MeshBasicMaterial({
        transparent: true,
        opacity: 0.95,
        depthWrite: false,
      }),
    );
    const arcGeometry = track(
      new TorusGeometry(spec.radius, 0.034, 10, 140, Math.PI * 2 * spec.fill),
    );
    const arc = new Mesh(arcGeometry, arcMaterial);
    spin.add(arc);

    const beadMaterial = track(new MeshBasicMaterial({ transparent: true }));
    const bead = new Mesh(
      track(new SphereGeometry(0.075, 18, 12)),
      beadMaterial,
    );
    const haloMaterial = track(
      new MeshBasicMaterial({
        transparent: true,
        opacity: 0.25,
        depthWrite: false,
      }),
    );
    const halo = new Mesh(
      track(new SphereGeometry(0.16, 16, 10)),
      haloMaterial,
    );
    bead.add(halo);
    // the bead sits at the end of the lit arc
    const end = Math.PI * 2 * spec.fill;
    bead.position.set(
      Math.cos(end) * spec.radius,
      Math.sin(end) * spec.radius,
      0,
    );
    spin.add(bead);

    rig.add(holder);
    return {
      spec,
      holder,
      spin,
      trackMaterial,
      arcMaterial,
      beadMaterial,
      haloMaterial,
    };
  });

  // --- dust
  const COUNT = window.innerWidth < 640 ? 260 : 520;
  const positions = new Float32Array(COUNT * 3);
  for (let i = 0; i < COUNT; i += 1) {
    const r = 1.4 + Math.random() * 3.2;
    const theta = Math.random() * Math.PI * 2;
    const phi = Math.acos(2 * Math.random() - 1);
    positions[i * 3] = r * Math.sin(phi) * Math.cos(theta);
    positions[i * 3 + 1] = r * Math.sin(phi) * Math.sin(theta) * 0.7;
    positions[i * 3 + 2] = r * Math.cos(phi);
  }
  const dustGeometry = track(new BufferGeometry());
  dustGeometry.setAttribute('position', new BufferAttribute(positions, 3));
  const dustMaterial = track(
    new PointsMaterial({
      size: 0.028,
      transparent: true,
      opacity: 0.6,
      depthWrite: false,
    }),
  );
  const dust = new Points(dustGeometry, dustMaterial);
  rig.add(dust);

  // --- colours (re-applied when the theme changes)
  function setColors(colors, light) {
    const a = new Color(colors.a);
    const b = new Color(colors.b);
    const c = new Color(colors.c);
    const byKey = { a, b, c };
    coreMaterial.uniforms.uA.value.copy(a);
    coreMaterial.uniforms.uB.value.copy(b);
    coreMaterial.uniforms.uLight.value = light ? 1 : 0;
    coreMaterial.blending = light ? NormalBlending : AdditiveBlending;
    rings.forEach((ring) => {
      const color = byKey[ring.spec.key];
      ring.trackMaterial.color.copy(color);
      ring.trackMaterial.opacity = light ? 0.28 : 0.22;
      ring.arcMaterial.color.copy(color);
      ring.beadMaterial.color.copy(color);
      ring.haloMaterial.color.copy(color);
      ring.haloMaterial.blending = light ? NormalBlending : AdditiveBlending;
      ring.haloMaterial.opacity = light ? 0.14 : 0.3;
    });
    dustMaterial.color.copy(light ? a : b);
    dustMaterial.opacity = light ? 0.45 : 0.6;
    dustMaterial.blending = light ? NormalBlending : AdditiveBlending;
    [coreMaterial, dustMaterial, ...rings.map((r) => r.haloMaterial)].forEach(
      (m) => {
        m.needsUpdate = true;
      },
    );
  }
  setColors(options.colors, options.light);

  // --- layout
  let width = 1;
  let height = 1;
  function place() {
    // anchor: centre as 0..1 of the canvas, radius of the outer ring in CSS pixels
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

  // --- pointer parallax (eased)
  const target = { x: 0, y: 0 };
  function onPointer(event) {
    target.x = (event.clientX / window.innerWidth - 0.5) * 2;
    target.y = (event.clientY / window.innerHeight - 0.5) * 2;
  }
  window.addEventListener('pointermove', onPointer, { passive: true });

  // --- loop
  let running = false;
  let frame = 0;
  let last = 0;
  let time = 0;
  let intro = options.animate ? 0 : 1; // 0 → 1 over the first ~1.6 s

  function step(dt) {
    time += dt;
    intro = Math.min(1, intro + dt / 1.6);
    const ease = 1 - (1 - intro) ** 4;
    coreMaterial.uniforms.uTime.value = time;
    core.rotation.y = time * 0.15;
    core.scale.setScalar(0.4 + 0.6 * ease);
    rings.forEach((ring, index) => {
      ring.spin.rotation.z =
        time * ring.spec.speed + (1 - ease) * (2.4 + index);
      const s = 0.55 + 0.45 * ease;
      ring.holder.scale.setScalar(s);
      ring.holder.rotation.x =
        ring.spec.tilt[0] + Math.sin(time * 0.3 + index) * 0.05;
    });
    dust.rotation.y = time * 0.02;
    world.rotation.y +=
      (target.x * 0.25 - world.rotation.y) * Math.min(1, dt * 3);
    world.rotation.x +=
      (target.y * 0.15 - world.rotation.x) * Math.min(1, dt * 3);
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
    pause: stop,
    resume: start,
    relayout() {
      place();
      if (!running) renderOnce();
    },
    dispose() {
      stop();
      observer.disconnect();
      window.removeEventListener('pointermove', onPointer);
      disposables.forEach((thing) => thing.dispose());
      renderer.dispose();
    },
  };
}
