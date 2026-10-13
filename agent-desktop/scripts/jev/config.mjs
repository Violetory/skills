import { homedir } from "node:os";
import { join } from "node:path";

export const loadConfig = () =>
  process.loadEnvFile(join(homedir(), ".config", "agent-desktop", "jev.env"));
