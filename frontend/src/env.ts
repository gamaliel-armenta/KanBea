import { defineEnvVars } from '@sveltejs/kit/env';

function required(name: string) {
	return (value: string | undefined) => {
		if (!value) {
			throw new Error(`Falta la variable de entorno ${name}. Revisa tu .env.`);
		}

		return value;
	};
}

export const variables = defineEnvVars({
	PUBLIC_SUPABASE_URL: {
		public: true,
		static: true,
		description: 'URL del proyecto de Supabase',
		schema: required('PUBLIC_SUPABASE_URL')
	},
	PUBLIC_SUPABASE_PUBLISHABLE_KEY: {
		public: true,
		static: true,
		description: 'Publishable key de Supabase (sb_publishable_...); también acepta la anon key legacy.',
		schema: required('PUBLIC_SUPABASE_PUBLISHABLE_KEY')
	},
	PUBLIC_API_URL: {
		public: true,
		static: true,
		description: 'URL base del backend .NET',
		schema: required('PUBLIC_API_URL')
	},
	PASSWORD_LOGIN: {
		public: false,
		static: false,
		description:
			'Habilita el formulario de login por contraseña. Activado por defecto; pon false para ocultarlo.',
		schema: (value) => value !== 'false'
	}
});
