import { MessageOutlined } from '@ant-design/icons';
import { PageContainer, ProCard } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Link, useAccess } from '@umijs/max';
import { Button, InputNumber, Popconfirm, Select, Space, Statistic, Table } from 'antd';
import { useState } from 'react';
import { graphql } from '@/gql';
import { LookupsQuery } from '@/queries';
import { runMutation } from '@/utils/api';
import { money, toCents } from '@/utils/format';

const Arrears = graphql(`
  query Arrears($streamId: ID, $minBalanceCents: Cents) {
    arrears(streamId: $streamId, minBalanceCents: $minBalanceCents) {
      balanceCents
      student {
        id
        admissionNo
        fullName
      }
      stream {
        name
      }
      contact {
        name
        phone
      }
    }
  }
`);

const SendReminders = graphql(`
  mutation SendReminders($streamId: ID, $minBalanceCents: Cents) {
    sendFeeReminders(streamId: $streamId, minBalanceCents: $minBalanceCents)
  }
`);

export default function ArrearsPage() {
  const access = useAccess();
  const lookups = useQuery(LookupsQuery);
  const [streamId, setStreamId] = useState<string | null>(null);
  const [minKes, setMinKes] = useState<number | null>(null);
  const variables = { streamId, minBalanceCents: minKes ? toCents(minKes) : null };
  const { data, loading } = useQuery(Arrears, { variables, fetchPolicy: 'network-only' });

  const rows = data?.arrears ?? [];
  const total = rows.reduce((sum, r) => sum + r.balanceCents, 0);
  const withPhone = rows.filter((r) => r.contact).length;

  return (
    <PageContainer content="Students who owe fees, largest balance first. Reminders go to each student's primary parent with the Paybill and account number.">
      <ProCard>
        <Space wrap size="large" style={{ marginBottom: 16 }}>
          <Select
            allowClear
            placeholder="All classes"
            style={{ width: 180 }}
            value={streamId}
            onChange={(v) => setStreamId(v ?? null)}
            options={(lookups.data?.streams ?? []).map((s) => ({ value: s.id, label: s.name }))}
          />
          <InputNumber
            placeholder="Owing at least (KES)"
            style={{ width: 200 }}
            min={0}
            value={minKes}
            onChange={(v) => setMinKes(v)}
          />
          <Statistic title="Students" value={rows.length} />
          <Statistic title="Total owed" value={money(total)} valueStyle={{ color: '#cf1322' }} />
          {access.canSendSms && (
            <Popconfirm
              title={`Send an SMS reminder to ${withPhone} parent(s)?`}
              description="Each parent gets their child's balance and how to pay."
              onConfirm={() => runMutation(SendReminders, variables, `Reminders queued for ${withPhone} parent(s)`)}
            >
              <Button type="primary" icon={<MessageOutlined />} disabled={!withPhone}>
                SMS reminders
              </Button>
            </Popconfirm>
          )}
        </Space>
        <Table
          rowKey={(r) => r.student.id}
          size="small"
          loading={loading}
          dataSource={rows}
          pagination={{ pageSize: 50 }}
          columns={[
            {
              title: 'Student',
              render: (_, r) => <Link to={`/students/${r.student.id}`}>{`${r.student.admissionNo} · ${r.student.fullName}`}</Link>,
            },
            { title: 'Class', render: (_, r) => r.stream?.name ?? '—' },
            { title: 'Parent', render: (_, r) => (r.contact ? `${r.contact.name} · ${r.contact.phone}` : 'No phone on file') },
            {
              title: 'Balance',
              align: 'right',
              sorter: (a, b) => a.balanceCents - b.balanceCents,
              render: (_, r) => <strong style={{ color: '#cf1322' }}>{money(r.balanceCents)}</strong>,
            },
          ]}
        />
      </ProCard>
    </PageContainer>
  );
}
