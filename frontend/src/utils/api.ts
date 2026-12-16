import type { OperationVariables, TypedDocumentNode } from '@apollo/client';
import { message } from 'antd';
import { client } from '@/apollo/client';

export function errorText(e: unknown): string {
  return e instanceof Error ? e.message : String(e);
}

/** Runs a query, always from the network. Throws on errors. */
export async function fetchQuery<TData, TVars extends OperationVariables>(
  query: TypedDocumentNode<TData, TVars>,
  variables?: TVars,
): Promise<TData> {
  const { data } = await client.query({ query, variables: variables as TVars, fetchPolicy: 'network-only' });
  return data as TData;
}

/**
 * Runs a mutation, shows `success` or the server's error message,
 * and returns the data (or null on failure).
 */
export async function runMutation<TData, TVars extends OperationVariables>(
  mutation: TypedDocumentNode<TData, TVars>,
  variables: TVars,
  success?: string,
): Promise<TData | null> {
  try {
    const { data } = await client.mutate({ mutation, variables });
    if (success) message.success(success);
    return (data as TData) ?? null;
  } catch (e) {
    message.error(errorText(e));
    return null;
  }
}
