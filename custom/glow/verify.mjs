// cab nodejs로 실행하는 점검 작업: AI 작업 공간을 열고 3.5초 머문 뒤 닫는다.
const task = await taskSpace("내 기능 점검");
try {
const page = task.page("p1");
await page.goto("https://example.com");
console.log("SPACE " + task.spaceId);
await new Promise((r) => setTimeout(r, 3500));
} finally { await task.finish(); }
console.log("DONE");
