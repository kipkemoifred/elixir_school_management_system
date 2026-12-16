import { ModalForm, PageContainer, ProCard, ProForm, ProFormDigit, ProFormText } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { useAccess } from '@umijs/max';
import { Alert, Button, message, Table, Tabs, Tag, Typography } from 'antd';
import StudentSelect from '@/components/StudentSelect';
import { graphql } from '@/gql';
import type { MpesaTransactionsQuery } from '@/gql/graphql';
import { runMutation } from '@/utils/api';
import { dateTime, money, toCents } from '@/utils/format';

const MpesaTransactions = graphql(`
  query MpesaTransactions {
    mpesaTransactions {
      id
      transId
      billRef
      amountCents
      msisdn
      payerName
      transTime
      status
      insertedAt
    }
    mySchool {
      paybill
      c2bCallbackBaseUrl
    }
  }
`);

const ResolveTxn = graphql(`
  mutation ResolveTxn($id: ID!, $studentId: ID!) {
    resolveMpesaTransaction(id: $id, studentId: $studentId) {
      id
    }
  }
`);

const Simulate = graphql(`
  mutation SimulatePayment($input: SimulatePaymentInput!) {
    simulateMpesaPayment(input: $input) {
      transId
      status
    }
  }
`);

type Txn = MpesaTransactionsQuery['mpesaTransactions'][number];

const STATUS: Record<string, { color: string; label: string }> = {
  matched: { color: 'green', label: 'Matched automatically' },
  unmatched: { color: 'red', label: 'Needs a student' },
  resolved: { color: 'blue', label: 'Assigned by staff' },
};

export default function MpesaPage() {
  const access = useAccess();
  const { data, refetch, loading } = useQuery(MpesaTransactions, { fetchPolicy: 'network-only' });
  const txns = data?.mpesaTransactions ?? [];
  const unmatched = txns.filter((t) => t.status === 'unmatched');

  const columns = (withAction: boolean) => [
    { title: 'Received', render: (_: unknown, t: Txn) => dateTime(t.transTime ?? t.insertedAt) },
    { title: 'M-Pesa code', dataIndex: 'transId' },
    { title: 'Account typed', render: (_: unknown, t: Txn) => <Typography.Text code>{t.billRef || '(blank)'}</Typography.Text> },
    { title: 'Amount', align: 'right' as const, render: (_: unknown, t: Txn) => money(t.amountCents) },
    { title: 'Payer', render: (_: unknown, t: Txn) => [t.payerName, t.msisdn].filter(Boolean).join(' · ') },
    {
      title: 'Status',
      render: (_: unknown, t: Txn) => <Tag color={STATUS[t.status]?.color}>{STATUS[t.status]?.label ?? t.status}</Tag>,
    },
    ...(withAction
      ? [
          {
            title: '',
            render: (_: unknown, t: Txn) => (
              <ModalForm
                title={`Assign ${money(t.amountCents)} (${t.transId})`}
                trigger={<Button type="link">Assign to student</Button>}
                modalProps={{ destroyOnHidden: true }}
                onFinish={async (v) => {
                  const ok = await runMutation(
                    ResolveTxn,
                    { id: t.id, studentId: v.studentId },
                    'Payment assigned and receipt sent',
                  );
                  refetch();
                  return !!ok;
                }}
              >
                <Alert
                  style={{ marginBottom: 16 }}
                  message={`The parent typed account "${t.billRef || '(blank)'}". Pick the student this payment is for.`}
                />
                <StudentSelect />
              </ModalForm>
            ),
          },
        ]
      : []),
  ];

  return (
    <PageContainer content="Paybill payments arrive automatically from Safaricom. Those whose account number matched an admission number are already on the student's statement.">
      <Tabs
        items={[
          {
            key: 'unmatched',
            label: `Unmatched (${unmatched.length})`,
            children: (
              <ProCard>
                <Table rowKey="id" size="small" loading={loading} dataSource={unmatched} columns={columns(true)} pagination={false} />
              </ProCard>
            ),
          },
          {
            key: 'all',
            label: 'All Paybill payments',
            children: (
              <ProCard>
                <Table rowKey="id" size="small" loading={loading} dataSource={txns} columns={columns(false)} />
              </ProCard>
            ),
          },
          {
            key: 'setup',
            label: 'Setup & test',
            children: (
              <ProCard direction="column" gutter={[0, 16]}>
                {access.canSettings && data?.mySchool.c2bCallbackBaseUrl && (
                  <ProCard title="Daraja C2B Register URL" bordered>
                    <Typography.Paragraph>
                      Register these with Safaricom for Paybill <strong>{data.mySchool.paybill ?? '(set in School settings)'}</strong>. They
                      must be public HTTPS URLs in production.
                    </Typography.Paragraph>
                    <Typography.Paragraph copyable>{`${data.mySchool.c2bCallbackBaseUrl}/confirmation`}</Typography.Paragraph>
                    <Typography.Paragraph copyable>{`${data.mySchool.c2bCallbackBaseUrl}/validation`}</Typography.Paragraph>
                  </ProCard>
                )}
                <ProCard title="Simulate a Paybill payment" bordered>
                  <Typography.Paragraph type="secondary">
                    Sends a fake Safaricom confirmation through the real processing code. Works only when the server has the
                    simulator enabled (development and pilots).
                  </Typography.Paragraph>
                  <ProForm
                    layout="inline"
                    submitter={{ searchConfig: { submitText: 'Simulate payment' }, resetButtonProps: false }}
                    onFinish={async (v) => {
                      const data = await runMutation(Simulate, {
                        input: { account: v.account, amountCents: toCents(v.amount), payerName: v.payerName || null },
                      });
                      if (data) {
                        const r = data.simulateMpesaPayment;
                        message.success(`${r.transId}: ${STATUS[r.status]?.label ?? r.status}`);
                        refetch();
                      }
                      return true;
                    }}
                  >
                    <ProFormText name="account" label="Account no." placeholder="e.g. SR001" rules={[{ required: true }]} />
                    <ProFormDigit name="amount" label="KES" min={1} rules={[{ required: true }]} />
                    <ProFormText name="payerName" label="Payer name" placeholder="optional" />
                  </ProForm>
                </ProCard>
              </ProCard>
            ),
          },
        ]}
      />
    </PageContainer>
  );
}
