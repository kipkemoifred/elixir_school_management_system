import { ApolloProvider } from '@apollo/client/react';
import type { RunTimeLayoutConfig } from '@umijs/max';
import { history } from '@umijs/max';
import { client } from './apollo/client';
import { getTokens } from './auth';
import AccountMenu from './components/AccountMenu';
import type { MeQuery as MeQueryType } from './gql/graphql';
import { MeQuery } from './queries';

export type Me = NonNullable<MeQueryType['me']>;
export type InitialState = { me: Me | null };

const PUBLIC_PATHS = ['/login', '/parent/login'];

export async function getInitialState(): Promise<InitialState> {
  if (!getTokens()) return { me: null };
  try {
    const { data } = await client.query({ query: MeQuery, fetchPolicy: 'network-only' });
    return { me: data?.me ?? null };
  } catch {
    return { me: null };
  }
}

export const layout: RunTimeLayoutConfig = ({ initialState }) => ({
  title: initialState?.me?.school?.name ?? 'School MS',
  menu: { locale: false },
  layout: 'mix',
  avatarProps: {
    title: initialState?.me?.user.name,
    render: (_props, dom) => <AccountMenu>{dom}</AccountMenu>,
  },
  onPageChange: () => {
    const { pathname } = history.location;
    if (!initialState?.me && !PUBLIC_PATHS.includes(pathname)) {
      history.push(pathname.startsWith('/portal') ? '/parent/login' : '/login');
    }
  },
});

export function rootContainer(container: React.ReactNode) {
  return <ApolloProvider client={client}>{container}</ApolloProvider>;
}
