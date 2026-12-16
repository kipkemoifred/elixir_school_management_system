import type { CodegenConfig } from '@graphql-codegen/cli';

// The schema is dumped by the backend with `mix schema.dump`.
const config: CodegenConfig = {
  schema: '../schema.graphql',
  documents: ['src/**/*.{ts,tsx}', '!src/gql/**', '!src/.umi*/**'],
  ignoreNoDocuments: true,
  generates: {
    'src/gql/': {
      preset: 'client',
      presetConfig: { fragmentMasking: false },
      config: {
        scalars: { DateTime: 'string', Date: 'string', Cents: 'number' },
        enumsAsTypes: true,
      },
    },
  },
};

export default config;
