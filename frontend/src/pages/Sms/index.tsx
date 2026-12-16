import type { ProColumns } from '@ant-design/pro-components';
import { PageContainer, ProTable } from '@ant-design/pro-components';
import { Tag } from 'antd';
import { graphql } from '@/gql';
import type { SmsMessagesQuery } from '@/gql/graphql';
import { fetchQuery } from '@/utils/api';
import { dateTime } from '@/utils/format';

const SmsMessages = graphql(`
  query SmsMessages($kind: String, $page: Int, $pageSize: Int) {
    smsMessages(kind: $kind, page: $page, pageSize: $pageSize) {
      total
      entries {
        id
        to
        body
        kind
        status
        providerId
        error
        insertedAt
      }
    }
  }
`);

type Row = SmsMessagesQuery['smsMessages']['entries'][number];

const STATUS_COLOR: Record<string, string> = { sent: 'green', queued: 'blue', retrying: 'orange', failed: 'red' };

export default function SmsPage() {
  const columns: ProColumns<Row>[] = [
    { title: 'Time', search: false, render: (_, m) => dateTime(m.insertedAt), width: 170 },
    {
      title: 'Type',
      dataIndex: 'kind',
      valueType: 'select',
      valueEnum: { receipt: 'Receipt', fee_reminder: 'Fee reminder', results: 'Results', otp: 'Login code' },
      width: 120,
    },
    { title: 'To', dataIndex: 'to', search: false, width: 150 },
    { title: 'Message', dataIndex: 'body', search: false },
    {
      title: 'Status',
      search: false,
      width: 120,
      render: (_, m) => (
        <Tag color={STATUS_COLOR[m.status]} title={m.error ?? m.providerId ?? ''}>
          {m.status}
          {m.providerId === 'dev-log' ? ' (log only)' : ''}
        </Tag>
      ),
    },
  ];

  return (
    <PageContainer content="Every SMS the school has sent. In development, messages are written to the server log instead of being delivered.">
      <ProTable<Row>
        rowKey="id"
        columns={columns}
        pagination={{ defaultPageSize: 20 }}
        request={async (p) => {
          const data = await fetchQuery(SmsMessages, { kind: p.kind || null, page: p.current, pageSize: p.pageSize });
          return { data: data.smsMessages.entries, total: data.smsMessages.total, success: true };
        }}
      />
    </PageContainer>
  );
}
