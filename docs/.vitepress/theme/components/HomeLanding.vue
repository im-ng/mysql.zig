<script setup>
import { computed, onMounted, onUnmounted, ref } from "vue";
import { landingCodeHtml } from "./landingCode";

const current = ref(0);
const playing = ref(true);
const run = ref(1);
let timer;

const steps = [
  {
    lane: "call",
    label: "Pool created",
    title: "1 · The caller creates a pool",
    detail: "create(allocator, io, config) allocates a pool. No socket opens yet.",
    flags: "no socket",
    trace: "create → pool",
  },
  {
    lane: "call",
    label: "Session created",
    title: "2 · A session is created",
    detail: "createSession binds one connection to this unit of work.",
    flags: "ready",
    trace: "pool → session",
  },
  {
    lane: "call",
    label: "Query requested",
    title: "3 · A query is requested",
    detail: "queryRows takes a row struct, a statement, and an args tuple.",
    flags: "working",
    trace: "session → query",
  },
  {
    lane: "call",
    label: "Connection checked out",
    title: "4 · The pool checks out a socket",
    detail: "acquireConn waits up to 30 seconds for a free connection.",
    flags: "checked out",
    trace: "session → conn",
  },
  {
    lane: "call",
    label: "Handshake runs",
    title: "5 · Auth and TLS run",
    detail: "The driver negotiates SHA1 or SHA256 auth and upgrades to TLS when asked.",
    flags: "authenticated",
    trace: "conn → auth",
  },
  {
    lane: "result",
    label: "Rows decoded",
    title: "6 · The server returns rows",
    detail: "COM_QUERY results are decoded into the caller's struct by field order.",
    flags: "rows ✓",
    trace: "server → rows",
  },
  {
    lane: "result",
    label: "Connection returned",
    title: "7 · The socket goes back",
    detail: "releaseConn returns the connection to the pool, even on decode errors.",
    flags: "released ✓",
    trace: "conn → pool",
  },
  {
    lane: "result",
    label: "Value returned",
    title: "8 · Typed rows are returned",
    detail: "The caller frees the slice and deinitializes the session and pool.",
    flags: "Outcome.ok",
    trace: "rows → Ok",
  },
];

const trace = computed(() => steps.slice(0, current.value + 1).map((s) => s.trace));
const active = computed(() => steps[current.value]);

function select(index) {
  current.value = index;
  playing.value = false;
  clearInterval(timer);
}

function advance() {
  if (current.value < steps.length - 1) {
    current.value += 1;
  } else {
    current.value = 0;
    run.value += 1;
  }
}

onMounted(() => {
  timer = setInterval(advance, 1400);
});

onUnmounted(() => clearInterval(timer));
</script>

<template>
  <div class="fs-home">
    <section class="hero container">
      <div class="hero-grid">
        <div class="hero-copy">
          <div class="eyebrow">a native Zig driver for MySQL</div>
          <h1>mysql.zig<br /><span class="hl">a native Zig driver for MySQL</span></h1>
          <p class="lead">
            a native Zig driver for MySQL
          </p>
          <div class="cta">
            <a class="btn btn-accent" href="/start">Get started <span>→</span></a>
            <a class="btn" href="/guide">Read the guide</a>
          </div>
          <div class="band">
            <span class="band-tag">VERIFIED</span>
            <span><code>zig build test</code> · Debug + ReleaseSafe</span>
          </div>
        </div>

        <div class="hero-term">
          <div class="note">one logical call</div>
          <div class="term">
            <div class="term-bar">
              <span class="dot r"></span><span class="dot y"></span><span class="dot g"></span>
              <span class="term-title">call trace · run {{ run }}</span>
              <span class="term-status" :class="{ live: playing, paused: !playing }">
                {{ playing ? 'auto' : 'manual' }}
              </span>
            </div>
            <pre class="term-body"><span v-for="(line, i) in trace" :key="`${run}-${i}`" class="line"><span class="p">{{ '› ' }}</span>{{ line }}</span><span class="cursor">▋</span></pre>
          </div>
        </div>
      </div>
    </section>

    <section class="chain container">
      <div class="eyebrow">how a call runs</div>
      <h2>Watch a call go in. Watch the result come back.</h2>
      <p class="section-lead">
        The trace above plays on its own. Click any step below to take control and read
        what that layer does. The call goes inward through blue steps, and the result
        comes back outward through orange steps.
      </p>

      <div class="chain-grid">
        <div class="lane">
          <div class="lane-title">CALL · inward</div>
          <button
            v-for="(step, i) in steps.filter((s) => s.lane === 'call')"
            :key="'c' + i"
            class="step call-step"
            :class="{ active: current === i }"
            @click="select(i)"
          >
            <span class="num">{{ i + 1 }}</span>{{ step.label }}
          </button>
        </div>

        <div class="lane">
          <div class="lane-title">RESULT · outward</div>
          <button
            v-for="(step, i) in steps.filter((s) => s.lane === 'result')"
            :key="'r' + i"
            class="step result-step"
            :class="{ active: current === i + 4 }"
            @click="select(i + 4)"
          >
            <span class="num">{{ i + 5 }}</span>{{ step.label }}
          </button>
        </div>
      </div>

      <div class="detail">
        <div>
          <h3>{{ active.title }}</h3>
          <p>{{ active.detail }}</p>
        </div>
        <code>{{ active.flags }}</code>
      </div>

      <div class="code-preview">
        <div class="code-head">
          <span class="code-file">src/main.zig</span>
          <span class="code-note">complete · copy and run</span>
        </div>
        <div v-html="landingCodeHtml"></div>
      </div>

      <p class="short-note">
        The first line is the whole composition. The list is outermost first, so
        every layer sees the final result. An early return takes the short path:
        <code>mysql → result</code>. No user call, no recorded outcome.
        Each layer has one job and one place in the chain.
      </p>
    </section>

    <section class="cards container">
      <div class="card">
        <h3>One clear API</h3>
        <p>The module exposes a small, typed surface you can learn in one sitting.</p>
      </div>
      <div class="card">
        <h3>Values, not globals</h3>
        <p><code>mysql</code> keeps state in values you can pass, test and reason about.</p>
      </div>
      <div class="card">
        <h3>Pinned toolchain</h3>
        <p>Zig 0.17.0 in CI and locally. The same checks run in both places.</p>
      </div>
      <div class="card">
        <h3>Tested by default</h3>
        <p><code>zig build test</code> runs in Debug and ReleaseSafe.</p>
      </div>
    </section>

    <section class="more container">
      <div class="eyebrow">keep going</div>
      <h2>Pick the page that matches your week</h2>
      <p class="section-lead">
        Three short paths. Each one ends with material you can use in a review, not
        just a list of API names.
      </p>

      <div class="paths">
        <a class="path" href="/guide">
          <span class="eyebrow">beginner</span>
          <h3>Learn the basics</h3>
          <p>Set up the project, run the tests and write the first small program.</p>
          <span class="path-meta">Guide → Examples</span>
        </a>

        <a class="path" href="/architecture">
          <span class="eyebrow">intermediate</span>
          <h3>Understand the machine</h3>
          <p>Open the module map, follow one call and learn the exact result rules.</p>
          <span class="path-meta">Architecture → API</span>
        </a>

        <a class="path" href="/operations">
          <span class="eyebrow">shipping</span>
          <h3>Run and operate</h3>
          <p>Build, configure, observe and troubleshoot a real deployment.</p>
          <span class="path-meta">Operations → Changelog</span>
        </a>
      </div>

      <div class="verify">
        <div>
          <div class="eyebrow">verify locally</div>
          <h3>Three commands, no surprises</h3>
          <p>
            The same checks run in CI. The documentation examples are compiled, so
            snippets cannot quietly drift from the library.
          </p>
        </div>
        <div class="term small">
          <div class="term-bar">
            <span class="dot r"></span><span class="dot y"></span><span class="dot g"></span>
            <span class="term-title">shell</span>
          </div>
          <pre class="term-body"><span class="line"><span class="p">$ </span>zig build test</span><span class="line ok">Debug + ReleaseSafe</span><span class="line"><span class="p">$ </span>bun run docs:build</span><span class="line ok">docs OK</span><span class="line"><span class="p">$ </span>zig fmt --check</span><span class="line ok">clean</span></pre>
        </div>
      </div>
    </section>
  </div>
</template>
