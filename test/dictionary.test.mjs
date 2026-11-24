// The terms scripts/vela.js uses from Vela's AppleScript dictionary.
//
// vela-terms.json lists them, and scripts/check-vela-terms.mjs checks that
// Vela.sdef has each one (CI runs it against Vela's next and main, on every
// push and every night). The tests here keep that list honest: every term
// vela.js uses is in it, and it has none vela.js doesn't use. termsInJXA, in
// check-vela-terms.mjs, says how the terms are found and what that misses.
//
// With a Vela.sdef on this Mac (VELA_SDEF, or a Vela checkout beside this
// repository, as scripts/check-vela-terms.mjs finds it), two more run: every
// listed term is in it, and dictionary-terms.applescript, the AppleScript for
// each Apple event vela.js sends, compiles against it. Without one they're
// skipped.

import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { describe, test } from "node:test";
import { fileURLToPath } from "node:url";
import vm from "node:vm";
import {
  checkTerms,
  jxaName,
  localSdef,
  parseSdef,
  readManifest,
  termsInJXA,
  unlistedTerms,
  unusedTerms,
} from "../scripts/check-vela-terms.mjs";

const here = dirname(fileURLToPath(import.meta.url));
const workflow = join(here, "..");
const source = readFileSync(join(workflow, "scripts", "vela.js"), "utf8");
const manifest = readManifest(join(workflow, "vela-terms.json"));
const sdef = localSdef();
const noSdef = !sdef && "no Vela.sdef on this Mac: set VELA_SDEF, or check out Vela beside this repository";

describe("vela-terms.json", () => {
  test("lists every term vela.js uses", () => {
    assert.deepEqual(unlistedTerms(manifest, termsInJXA(source)), [], "add these to vela-terms.json");
  });

  test("lists only terms vela.js uses", () => {
    assert.deepEqual(unusedTerms(manifest, source), [], "vela.js doesn't use these: take them out of vela-terms.json");
  });

  test("the terms are found where vela.js uses them", () => {
    // If the way vela.js is written changes so that termsInJXA no longer
    // sees these, the two tests above mean less: say so here.
    const uses = termsInJXA(source);
    const has = (kind, term, of = "") => uses.some((use) => use.kind === kind && use.term === term && use.of === of);
    assert.ok(has("application", "scripting version"), "app.scriptingVersion()");
    assert.ok(has("application", "conversations"), "app.conversations");
    assert.ok(has("application", "send message"), "app.sendMessage(…)");
    assert.ok(has("parameter", "to", "send message"), "app.sendMessage(text, { to: … })");
    assert.ok(has("respondsTo", "mark read", "conversation"), "app.markRead(target())");
    assert.ok(has("property", "network name", "conversation"), "COLUMNS");
  });

  test("COLUMNS names each property as JXA does", () => {
    const context = vm.createContext({});
    vm.runInContext(source, context);
    for (const [jxa, term] of vm.runInContext("COLUMNS", context)) assert.equal(jxaName(term), jxa);
  });
});

describe("against Vela.sdef on this Mac", { skip: noSdef }, () => {
  test("it has every term in vela-terms.json", () => {
    const results = checkTerms(manifest, parseSdef(readFileSync(sdef.path, "utf8")));
    const missing = results.filter((result) => !result.found).map(({ term, note }) => (note ? `${term}: ${note}` : term));
    assert.deepEqual(missing, [], `not in ${sdef.label}`);
  });

  test("the AppleScript for each Apple event compiles against it", { skip: process.platform !== "darwin" && "osacompile is macOS only" }, () => {
    // A stand-in with Vela.sdef and nothing to run: osacompile reads its
    // dictionary from the bundle, and nothing launches or asks permission.
    const folder = mkdtempSync(join(tmpdir(), "vela-alfred-terms-"));
    try {
      const standIn = join(folder, "VelaTerms.app");
      mkdirSync(join(standIn, "Contents", "Resources"), { recursive: true });
      copyFileSync(sdef.path, join(standIn, "Contents", "Resources", "Vela.sdef"));
      writeFileSync(join(standIn, "Contents", "Info.plist"), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.example.vela-alfred-terms</string>
<key>CFBundleName</key><string>VelaTerms</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSAppleScriptEnabled</key><true/>
<key>OSAScriptingDefinition</key><string>Vela.sdef</string>
</dict></plist>
`);
      const compile = (text, name) => {
        const file = join(folder, `${name}.applescript`);
        writeFileSync(file, text.replaceAll("VELA_TERMS_APP", standIn));
        execFileSync("/usr/bin/osacompile", ["-o", join(folder, `${name}.scpt`), file], { stdio: "pipe" });
        return execFileSync("/usr/bin/osadecompile", [join(folder, `${name}.scpt`)], { encoding: "utf8" });
      };
      const terms = readFileSync(join(here, "dictionary-terms.applescript"), "utf8");
      let decompiled;
      try {
        decompiled = compile(terms, "terms");
      } catch (error) {
        assert.fail(`dictionary-terms.applescript doesn't compile against ${sdef.label}:\n${error.stderr ?? error.message}`);
      }
      // osadecompile can't find the stand-in by the name the script keeps,
      // so it shows the raw codes each term compiled to: they must be Vela's.
      for (const code of [
        "every «class VCnv»", "«class VNtN» of every", "«class VKnd» of every", "«class VUnr» of every",
        "«class VMen» of every", "«class VJnd» of every", "«class VMut» of every", "«class VCnv» id conversationID",
        "«event Velashow» target", "«event VelaCtUp» target", "«event VelaRcap» target", "«event VelaMkRd» target",
        "set counted to «event VelaMkAl»", "«event VelaSend» messageText given «class VsTo»:target",
        "«event VelaDrft» messageText given «class VdTo»:target", "«constant VCkdVKch», «constant VCkdVKpv»",
      ]) {
        assert.ok(decompiled.includes(code), `${code} not in:\n${decompiled}`);
      }
      // `scripting version` is new in Vela 1.5; any code will do.
      assert.match(decompiled, /return «class [^»]{4}»\s+end tell\s+end readScriptingVersion/);
      assert.ok(!decompiled.includes("«class VNet»"), "a variable is named like one of Vela's terms");
      // A term that isn't in the dictionary doesn't compile, so the check means something.
      const misspelled = terms.replace("set counted to mark all read", "set counted to mark everything read");
      assert.throws(() => compile(misspelled, "misspelled"));
    } finally {
      rmSync(folder, { recursive: true, force: true });
    }
  });
});
