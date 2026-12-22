// Exit successfully only when ELDO has no active work or pending handoff.
import { readFileSync, readdirSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { pathToFileURL } from "node:url";

const home = homedir();
// 0.8.25부터 파일명에 빌드 해시가 들어간다. 내보낸 이름이 하나일 때만 사용한다.
const lib = join(home, ".connect-ai/connect-ai-browser/current/lib");
const modules = readdirSync(lib);
const matches = modules.includes("spaces.mjs") ? ["spaces.mjs"] :
    modules.filter(name => name.endsWith(".mjs") &&
        /\bas hasActiveTransition\b/.test(readFileSync(join(lib, name), "utf8")));
if (matches.length !== 1) throw new Error("ELDO 작업 상태 모듈 확인 실패");
const { hasActiveTransition } = await import(pathToFileURL(join(lib, matches[0])));
if (typeof hasActiveTransition !== "function") throw new Error("ELDO 작업 상태 함수 확인 실패");
let records;
try {
    records = JSON.parse(readFileSync(join(home, ".connect-ai/browser/spaces.json"), "utf8")).spaces;
} catch (error) {
    if (error.code === "ENOENT") process.exit(0);
    throw error;
}
if (!records || typeof records !== "object" || Array.isArray(records)) process.exit(1);

const active = Object.values(records).some((space) => {
    if (!space || !space.pages || hasActiveTransition(space)) return true;
    if (space.ownership === "agentDelegatedToUser") return true;
    return Object.keys(space.pages).length > 0 && !space.doneAt && !space.show?.ended;
});
process.exit(active ? 1 : 0);
