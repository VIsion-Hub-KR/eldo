import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";
import {runInNewContext} from "node:vm";

const spec = JSON.parse(readFileSync(new URL("./mod.json", import.meta.url), "utf8"));
const patch = spec.patches.find(p => p.target === "bridge/wall.js");

// Run the same script that the custom patcher appends to Live Wall.
function fixture() {
  const spacesRaw = [{id: 281, groupId: 7, tabs: [{tabId: 11}], state: "work"}];
  const owned = {tabs: {11: {groupId: 7}}, groups: {7: {windowId: 8}}};
  const tab = {groupId: 7, windowId: 8};
  const group = {title: "mcp", color: "orange", windowId: 8};
  const local = {};
  const writes = [];
  let next, changed, updated;
  const chrome = {
    storage: {
      session: {get: async () => ({spacesRaw, owned, profileId: "default"})},
      local: {get: async () => local, set: async patch => Object.assign(local, patch)},
      onChanged: {addListener(fn) { changed = fn; }}
    },
    tabs: {get: async id => id === 11 ? tab : null},
    tabGroups: {
      get: async id => id === 7 ? group : null,
      update: async (id, changes) => {
        writes.push({id, ...changes});
        return Object.assign(group, changes);
      },
      onUpdated: {addListener(fn) { updated = fn; }}
    }
  };
  runInNewContext(patch.ops[0].text, {
    chrome, setTimeout(fn) { next = fn; }, clearTimeout() { next = null; }
  }, {timeout: 1000});
  return {
    spacesRaw, owned, tab, group, writes, local,
    flush: async () => { const fn = next; next = null; await fn(); },
    onGroup: () => updated(group),
    onSpace: () => changed({spacesRaw: {}}, "session")
  };
}

test("repair an existing group and preserve the name through handoff", async () => {
  const f = fixture();
  await f.flush();
  assert.deepEqual(f.writes, [{id: 7, title: "#281 mcp"}]);
  assert.equal(f.local.eldoKnownAiGroupTitles[0], "#281 mcp");
  f.spacesRaw[0].state = "human";
  f.group.color = "yellow";
  f.onSpace();
  await f.flush();
  assert.equal(f.writes.length, 1);
  assert.equal(f.group.color, "yellow");
  f.group.title = "mcp";
  f.onGroup();
  await f.flush();
  assert.equal(f.group.title, "#281 mcp");
  assert.equal(f.writes.length, 2);
});

test("preserve the role and replace stale numbers without stacking prefixes", async () => {
  const f = fixture();
  f.group.title = "#99 Writer";
  await f.flush();
  assert.equal(f.group.title, "#281 Writer");
});

for (const [name, change] of Object.entries({
  "different profile": f => { f.spacesRaw[0].profile = "other"; },
  "unowned tab": f => { delete f.owned.tabs[11]; },
  "unowned group": f => { delete f.owned.groups[7]; },
  "moved tab": f => { f.tab.groupId = 42; },
  "wrong window": f => { f.group.windowId = 42; },
  "duplicate owner": f => { f.spacesRaw.push({...f.spacesRaw[0], id: 282}); },
  "finished space": f => { f.spacesRaw[0].state = "done"; },
  "done pool": f => { f.owned.groups[7].isDonePool = true; },
  "done label": f => { f.group.title = "Done"; },
  "invalid ID": f => { f.spacesRaw[0].id = 0; },
  "manually changed title": f => { f.owned.groups[7]._tabTitle = "Writer"; }
})) {
  test("ignore " + name, async () => {
    const f = fixture();
    change(f);
    await f.flush();
    assert.deepEqual(f.writes, []);
  });
}
