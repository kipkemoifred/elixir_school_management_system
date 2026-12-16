import { PlusOutlined } from '@ant-design/icons';
import { ModalForm, PageContainer, ProCard, ProFormSelect, ProFormText } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Link, useAccess } from '@umijs/max';
import { Button, Table, Tag } from 'antd';
import { graphql } from '@/gql';
import { LookupsQuery } from '@/queries';
import { runMutation } from '@/utils/api';
import { dateTime } from '@/utils/format';

const ExamsQuery = graphql(`
  query Exams {
    exams {
      id
      name
      status
      publishedAt
      term {
        id
        label
      }
    }
  }
`);

const CreateExam = graphql(`
  mutation CreateExam($input: ExamInput!) {
    createExam(input: $input) {
      id
    }
  }
`);

export default function ExamsPage() {
  const access = useAccess();
  const lookups = useQuery(LookupsQuery);
  const { data, refetch, loading } = useQuery(ExamsQuery, { fetchPolicy: 'network-only' });

  return (
    <PageContainer
      content="Create an exam → teachers enter marks → generate report cards and add remarks → publish (marks lock, parents get an SMS and can see the report card)."
      extra={
        access.canManageExams && (
          <ModalForm
            title="New exam"
            trigger={
              <Button type="primary" icon={<PlusOutlined />}>
                New exam
              </Button>
            }
            modalProps={{ destroyOnHidden: true }}
            onFinish={async (v) => {
              const ok = await runMutation(CreateExam, { input: { termId: v.termId, name: v.name } }, 'Exam created');
              refetch();
              return !!ok;
            }}
          >
            <ProFormSelect
              name="termId"
              label="Term"
              rules={[{ required: true }]}
              options={(lookups.data?.terms ?? []).map((t) => ({ value: t.id, label: t.label }))}
            />
            <ProFormText name="name" label="Name" placeholder="e.g. Opener, Mid-Term, End Term" rules={[{ required: true }]} />
          </ModalForm>
        )
      }
    >
      <ProCard>
        <Table
          rowKey="id"
          loading={loading}
          dataSource={data?.exams ?? []}
          columns={[
            { title: 'Exam', render: (_, e) => <Link to={`/exams/${e.id}`}>{e.name}</Link> },
            { title: 'Term', render: (_, e) => e.term.label },
            {
              title: 'Status',
              render: (_, e) =>
                e.status === 'published' ? (
                  <Tag color="green">Published {dateTime(e.publishedAt)}</Tag>
                ) : (
                  <Tag color="orange">Draft — marks open</Tag>
                ),
            },
          ]}
        />
      </ProCard>
    </PageContainer>
  );
}
