import { defineSingleProviderPluginEntry } from "openclaw/plugin-sdk/provider-entry";
import { projectRows } from "./models.js";

export default defineSingleProviderPluginEntry({
  id: "hostlinku",
  name: "Hostlinku",
  description: "Discover Hostlinku models for the connected account",
  provider: {
    label: "Hostlinku",
    docsPath: "https://docs.hostlinku.com/getting-started#tool-setup",
    auth: [{
      methodId: "api-key",
      label: "Hostlinku API key",
      hint: "Hostlinku Console",
      optionKey: "hostlinkuApiKey",
      flagName: "--hostlinku-api-key",
      envVar: "HOSTLINKU_API_KEY",
      promptMessage: "Enter your Hostlinku API key"
    }],
    catalog: {
      buildProvider: () => ({
        api: "openai-completions",
        baseUrl: "https://api.hostlinku.com/v1",
        models: []
      }),
      discoveryMode: "strict",
      liveModelDiscovery: { projectRows }
    }
  }
});
