// Exercise only the installed title functions. No interaction with live tabs.
import {readFileSync} from "node:fs";
import {join} from "node:path";
import {runInNewContext} from "node:vm";
import assert from "node:assert/strict";
const file = name => readFileSync(join(process.argv[2], name), "utf8");
const entry = JSON.parse(file("manifest.json")).background.service_worker;
for (const name of new Set(["sw.js",entry])) {
  const src = file(name);
  for (const tag of ["NUMBER","REMEMBER"])
    assert.equal(src.split("/* VH-SPACE-"+tag+" */").length,2,tag+" "+name);
  const fn = src.match(/function ([\w$]+)\([\w$]+,\s*[\w$]+\)\s*\{\s*(?:let|const) [\w$]+\s*=\s*\/\* VH-SPACE-NUMBER \*\/[^{}]+return\s*\{[^{}]*\}\s*;?\s*\}/)?.[0];
  assert.ok(fn,"group title function");
  const role = fn.match(/\+([\w$]+)\([\w$]+\.agent\)/)[1];
  const start = src.indexOf("function "+role+"(");
  const label = src.slice(start,src.indexOf("}",start)+1);
  const present = runInNewContext(label+"\n("+fn+")",{}, {timeout:500});
  const cases = [
    [{id:281}, "#281 mcp","orange"],
    [{id:281,state:"human"}, "#281 mcp","yellow"],
    [{id:"281",approval:true}, "#281 mcp","yellow"],
    [{id:282,groupId:281}, "#282 mcp","orange"],
    [{id:1,agent:"writer"}, "#1 Writer","orange"],
    [{id:1000,state:"done"}, "Done","grey"],
    [{}, "mcp","orange"],
    [{id:0}, "mcp","orange"],
    [{id:"invalid"}, "mcp","orange"]
  ];
  for (const single of [true,false]) for (const [item,title,color] of cases) {
    const result = present({agent:"mcp",state:"work",...item},single);
    assert.equal(result.title,title);
    assert.equal(result.color,color);
  }
  const remember=src.match(/"eldoKnownAiGroupTitles";\s*async function ([\w$]+)\(/)[1];
  assert.ok(src.split("/* VH-SPACE-REMEMBER */")[1].trimStart().startsWith(remember+"("));
  console.log(name,"18 title and color cases passed, restore hook present");
}
