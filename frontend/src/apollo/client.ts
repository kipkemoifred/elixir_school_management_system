import { ApolloClient, ApolloLink, HttpLink, InMemoryCache } from '@apollo/client';
import { SetContextLink } from '@apollo/client/link/context';
import { getAccessToken } from '../auth';

const authLink = new SetContextLink(async (prevContext) => {
  const token = await getAccessToken();
  return token
    ? { headers: { ...prevContext.headers, authorization: `Bearer ${token}` } }
    : {};
});

export const client = new ApolloClient({
  link: ApolloLink.from([authLink, new HttpLink({ uri: '/api/graphql' })]),
  cache: new InMemoryCache(),
  defaultOptions: {
    watchQuery: { fetchPolicy: 'cache-and-network' },
  },
});
