import { defineConfig } from "cf/config";

/**
 * Secret-like files were detected but not read or migrated: .env, .env.example. Only `secrets.required` entries are migrated.
 * @see https://developers.cloudflare.com/workers/configuration/secrets/
 */

/**
 * This migration needs manual work. Resolve every TODO in this file, then remove the error below.
 */
/**
 * TODO(@cloudflare): cf migrate: pages_build_output_dir: The Pages configuration is not supported by the new config and was not migrated.
 * @see https://developers.cloudflare.com/workers/wrangler/configuration/
 */
throw new Error("Migration incomplete. Resolve every cf migrate TODO in `cloudflare.config.ts`.");

export default defineConfig({
	worker: {
		name: "kanbea",
		compatibilityDate: "2026-12-14",
		/**
		 * TODO(@cloudflare): cf migrate: The Pages configuration is not supported by the new config and was not migrated.
		 * @see https://developers.cloudflare.com/workers/wrangler/configuration/
		 */
	},
});
