import { ModalForm, PageContainer, ProCard, ProFormText } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { useAccess } from '@umijs/max';
import { Alert, Button, InputNumber, message, Popconfirm, Select, Space, Table, Typography } from 'antd';
import { useEffect, useState } from 'react';
import { graphql } from '@/gql';
import { LookupsQuery } from '@/queries';
import { runMutation } from '@/utils/api';
import { money, toCents } from '@/utils/format';

const FeeStructure = graphql(`
  query FeeStructure($termId: ID!) {
    feeItems {
      id
      name
    }
    gradeLevels {
      id
      name
    }
    feeStructure(termId: $termId) {
      id
      amountCents
      gradeLevel {
        id
      }
      feeItem {
        id
      }
    }
  }
`);

const SetFeeLine = graphql(`
  mutation SetFeeLine($input: FeeLineInput!) {
    setFeeLine(input: $input) {
      id
    }
  }
`);

const CreateFeeItem = graphql(`
  mutation CreateFeeItem($name: String!) {
    createFeeItem(name: $name) {
      id
    }
  }
`);

const GenerateInvoices = graphql(`
  mutation GenerateInvoices($termId: ID!) {
    generateInvoices(termId: $termId) {
      created
      skipped
      totalCents
    }
  }
`);

export default function FeeStructurePage() {
  const access = useAccess();
  const lookups = useQuery(LookupsQuery);
  const [termId, setTermId] = useState<string | undefined>();

  useEffect(() => {
    if (!termId && lookups.data?.terms.length) {
      const today = new Date().toISOString().slice(0, 10);
      // The term containing today, else the latest one that has started (holidays).
      const started = lookups.data.terms
        .filter((t) => t.startsOn <= today)
        .sort((a, b) => b.startsOn.localeCompare(a.startsOn));
      setTermId((started[0] ?? lookups.data.terms[0]).id);
    }
  }, [lookups.data, termId]);

  const { data, refetch, loading } = useQuery(FeeStructure, {
    variables: { termId: termId ?? '' },
    skip: !termId,
    fetchPolicy: 'network-only',
  });

  const amount = (gradeId: string, itemId: string) =>
    data?.feeStructure.find((l) => l.gradeLevel.id === gradeId && l.feeItem.id === itemId)?.amountCents ?? 0;

  const grades = data?.gradeLevels ?? [];
  const items = data?.feeItems ?? [];
  const termLabel = lookups.data?.terms.find((t) => t.id === termId)?.label;

  const save = async (gradeLevelId: string, feeItemId: string, kes: number | null) => {
    if (!termId || toCents(kes) === amount(gradeLevelId, feeItemId)) return;
    await runMutation(SetFeeLine, { input: { termId, gradeLevelId, feeItemId, amountCents: toCents(kes) } }, 'Saved');
    refetch();
  };

  return (
    <PageContainer content="Set what each grade pays per term, then generate invoices. Students already invoiced for the term are skipped, so it is safe to run again after admitting new students.">
      <ProCard>
        <Space wrap style={{ marginBottom: 16 }}>
          <Select
            style={{ width: 200 }}
            value={termId}
            onChange={setTermId}
            options={(lookups.data?.terms ?? []).map((t) => ({ value: t.id, label: t.label }))}
          />
          {access.canManageFinance && (
            <>
              <ModalForm
                title="New fee item"
                trigger={<Button>Add fee item</Button>}
                modalProps={{ destroyOnHidden: true }}
                onFinish={async (v) => {
                  const ok = await runMutation(CreateFeeItem, { name: v.name }, 'Fee item added');
                  refetch();
                  return !!ok;
                }}
              >
                <ProFormText name="name" label="Name" placeholder="e.g. Boarding, Uniform" rules={[{ required: true }]} />
              </ModalForm>
              <Popconfirm
                title={`Generate ${termLabel} invoices?`}
                description="Every enrolled student is billed by their grade's fee structure and it is added to their balance."
                onConfirm={async () => {
                  if (!termId) return;
                  const d = await runMutation(GenerateInvoices, { termId });
                  if (d) {
                    const r = d.generateInvoices;
                    message.success(`${r.created} invoices created (${money(r.totalCents)}). ${r.skipped} skipped.`, 6);
                  }
                }}
              >
                <Button type="primary">Generate invoices</Button>
              </Popconfirm>
            </>
          )}
        </Space>
        {grades.length === 0 && !loading && (
          <Alert type="info" showIcon message="Add grade levels first in Setup → Classes & subjects." />
        )}
        <Table
          rowKey="id"
          size="small"
          loading={loading}
          pagination={false}
          dataSource={items}
          scroll={{ x: true }}
          columns={[
            { title: 'Fee item (KES)', dataIndex: 'name', fixed: 'left' },
            ...grades.map((g) => ({
              title: g.name,
              key: g.id,
              render: (_: unknown, item: { id: string }) =>
                access.canManageFinance ? (
                  <InputNumber
                    key={`${termId}-${g.id}-${item.id}-${amount(g.id, item.id)}`}
                    min={0}
                    precision={0}
                    style={{ width: 120 }}
                    defaultValue={amount(g.id, item.id) / 100 || undefined}
                    placeholder="0"
                    onBlur={(e) => save(g.id, item.id, e.target.value ? Number(e.target.value.replace(/,/g, '')) : 0)}
                  />
                ) : (
                  money(amount(g.id, item.id))
                ),
            })),
          ]}
          summary={() => (
            <Table.Summary.Row>
              <Table.Summary.Cell index={0}>
                <Typography.Text strong>Total per student</Typography.Text>
              </Table.Summary.Cell>
              {grades.map((g, i) => (
                <Table.Summary.Cell index={i + 1} key={g.id}>
                  <Typography.Text strong>
                    {money(items.reduce((sum, item) => sum + amount(g.id, item.id), 0))}
                  </Typography.Text>
                </Table.Summary.Cell>
              ))}
            </Table.Summary.Row>
          )}
        />
      </ProCard>
    </PageContainer>
  );
}
