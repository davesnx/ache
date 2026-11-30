// Charts of the benchmark history (bench/data.js, written by
// github-action-benchmark from benchmarks/vs/history.sh).
//
// A page sets window.BENCH_ADAPTER before loading this script: null draws one
// chart per case and metric with a line for each adapter; "eio", "miou" or
// "lwt" draws that adapter alone. A commit on the x axis, or a point, opens
// the commit on GitHub.

(function () {
  const ADAPTERS = ['eio', 'miou', 'lwt'];
  const COLORS = { eio: '#3273dc', miou: '#e5533d', lwt: '#2f9e44' };
  const METRICS = ['instructions', 'minor words', 'promoted words'];
  const adapter = window.BENCH_ADAPTER || null;

  const data = window.BENCHMARK_DATA;
  const suite = Object.values(data.entries)[0] || [];

  // "eio /fixed/5 keep-alive - instructions" -> eio, /fixed/5 keep-alive, instructions
  function parse(name) {
    const dash = name.lastIndexOf(' - ');
    const space = name.indexOf(' ');
    return {
      adapter: name.slice(0, space),
      kase: name.slice(space + 1, dash),
      metric: name.slice(dash + 3),
    };
  }

  const cases = [];
  const units = {};
  for (const entry of suite) {
    for (const bench of entry.benches) {
      const p = parse(bench.name);
      if (!cases.includes(p.kase)) cases.push(p.kase);
      units[p.metric] = bench.unit;
    }
  }

  const commits = suite.map((entry) => entry.commit);
  const labels = commits.map((c) => c.id.slice(0, 7));

  function values(adapterName, kase, metric) {
    const name = `${adapterName} ${kase} - ${metric}`;
    return suite.map((entry) => {
      const bench = entry.benches.find((b) => b.name === name);
      return bench ? bench.value : null;
    });
  }

  function openCommit(index) {
    const commit = commits[index];
    if (commit) window.open(commit.url, '_blank', 'noopener');
  }

  function firstLine(message) {
    return (message || '').split('\n')[0];
  }

  // A click in the plot opens the commit of the nearest point. Chart.js calls
  // onClick only inside the plot, so the commit labels under the x axis have
  // their own listener (axisClick).
  function onClick(event, elements) {
    if (elements.length > 0) openCommit(elements[0].index);
  }

  // The commit whose label under the x axis is under the pointer, hit-tested
  // against the labels as drawn (rotated or not); -1 if none.
  function axisIndex(chart, event) {
    const x = chart.scales.x;
    const { offsetX, offsetY } = event;
    if (offsetY < x.top || offsetY > x.bottom) return -1;
    const items = x.getLabelItems();
    const ctx = chart.ctx;
    for (let i = 0; i < items.length; i++) {
      const { label, font, textOffset, options } = items[i];
      const [tx, ty] = options.translation;
      const r = options.rotation;
      const dx = offsetX - tx;
      const dy = offsetY - ty;
      const u = dx * Math.cos(r) + dy * Math.sin(r);
      const v = -dx * Math.sin(r) + dy * Math.cos(r) - textOffset;
      ctx.save();
      ctx.font = font.string;
      const width = ctx.measureText(String(label)).width;
      ctx.restore();
      const left =
        options.textAlign === 'right' ? -width : options.textAlign === 'center' ? -width / 2 : 0;
      const top =
        options.textBaseline === 'top' ? 0 : options.textBaseline === 'bottom' ? -font.lineHeight : -font.lineHeight / 2;
      const slack = 2;
      if (u >= left - slack && u <= left + width + slack && v >= top - slack && v <= top + font.lineHeight + slack) {
        return x.ticks[i].value;
      }
    }
    return -1;
  }

  function axisClick(chart) {
    chart.canvas.addEventListener('click', (event) => {
      const index = axisIndex(chart, event);
      if (index >= 0) openCommit(index);
    });
    chart.canvas.addEventListener('mousemove', (event) => {
      const overAxis = axisIndex(chart, event) >= 0;
      const overPoint = chart.getActiveElements().length > 0;
      chart.canvas.style.cursor = overAxis || overPoint ? 'pointer' : 'default';
    });
  }

  function chart(container, title, datasets, unit) {
    const box = document.createElement('section');
    box.className = 'chart';
    const heading = document.createElement('h3');
    heading.textContent = title;
    box.appendChild(heading);
    const canvas = document.createElement('canvas');
    box.appendChild(canvas);
    container.appendChild(box);
    const instance = new Chart(canvas, {
      type: 'line',
      data: { labels, datasets },
      options: {
        animation: false,
        spanGaps: false,
        interaction: { mode: 'index', intersect: false },
        onClick,
        plugins: {
          legend: { display: datasets.length > 1 },
          tooltip: {
            callbacks: {
              title: (items) => {
                const c = commits[items[0].dataIndex];
                return [`${c.id.slice(0, 7)} ${firstLine(c.message)}`, c.timestamp];
              },
              label: (item) =>
                `${item.dataset.label}: ${item.parsed.y.toLocaleString()} ${unit}`,
            },
          },
        },
        scales: {
          x: { ticks: { color: '#3273dc', font: { family: 'monospace' } } },
          y: { beginAtZero: true, title: { display: true, text: unit } },
        },
      },
    });
    axisClick(instance);
  }

  function dataset(adapterName, kase, metric) {
    return {
      label: adapterName,
      data: values(adapterName, kase, metric),
      borderColor: COLORS[adapterName],
      backgroundColor: COLORS[adapterName],
      pointRadius: 3,
      pointHoverRadius: 6,
    };
  }

  function nav() {
    const links = [['all', 'index.html']].concat(ADAPTERS.map((a) => [a, `${a}.html`]));
    const el = document.getElementById('nav');
    for (const [name, href] of links) {
      const a = document.createElement('a');
      a.textContent = name;
      a.href = href;
      if ((adapter || 'all') === name) a.className = 'current';
      el.appendChild(a);
    }
  }

  function render() {
    nav();
    document.getElementById('updated').textContent = new Date(data.lastUpdate).toLocaleString();
    const main = document.getElementById('charts');
    for (const kase of cases) {
      const group = document.createElement('div');
      group.className = 'case';
      const heading = document.createElement('h2');
      heading.textContent = kase;
      group.appendChild(heading);
      const row = document.createElement('div');
      row.className = 'row';
      group.appendChild(row);
      for (const metric of METRICS) {
        const shown = adapter ? [adapter] : ADAPTERS;
        const datasets = shown
          .map((a) => dataset(a, kase, metric))
          .filter((d) => d.data.some((v) => v !== null));
        if (datasets.length === 0) continue;
        chart(row, metric, datasets, units[metric] || '');
      }
      if (row.children.length > 0) main.appendChild(group);
    }
  }

  render();
})();
