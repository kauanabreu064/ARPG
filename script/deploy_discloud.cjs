// Publish the already-built archive; never package local files or environment variables here.
const { discloud } = require("discloud.app");
const path = require("node:path");
const fs = require("node:fs");

async function main() {
  const token = process.env.DISCLOUD_TOKEN;
  if (!token) throw new Error("DISCLOUD_TOKEN não configurado no GitHub Actions.");

  const archive = path.resolve("tmp/arpg-discloud.zip");
  if (!fs.existsSync(archive)) throw new Error("Pacote Discloud não encontrado.");

  await discloud.login(token);
  const result = await discloud.apps.update("arpg", { file: archive });
  if (result?.status === "error" || result?.error) {
    throw new Error("A Discloud rejeitou a atualização: " + (result.message || "erro desconhecido"));
  }
  console.log("Atualização enviada para arpg na Discloud.");
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
