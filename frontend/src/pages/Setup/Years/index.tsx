import { PlusOutlined } from '@ant-design/icons';
import {
  ModalForm,
  PageContainer,
  ProCard,
  ProFormDateRangePicker,
  ProFormDigit,
  ProFormSwitch,
  ProFormText,
} from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Button, Empty, Popconfirm, Space, Table, Tag } from 'antd';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';
import { date } from '@/utils/format';

const Years = graphql(`
  query AcademicYears {
    academicYears {
      id
      name
      startsOn
      endsOn
      current
      terms {
        id
        number
        startsOn
        endsOn
      }
    }
  }
`);

const CreateYear = graphql(`
  mutation CreateYear($input: AcademicYearInput!) {
    createAcademicYear(input: $input) {
      id
    }
  }
`);

const CreateTerm = graphql(`
  mutation CreateTerm($input: TermInput!) {
    createTerm(input: $input) {
      id
    }
  }
`);

const SetCurrent = graphql(`
  mutation SetCurrentYear($id: ID!) {
    setCurrentYear(id: $id) {
      id
    }
  }
`);

export default function YearsPage() {
  const { data, refetch, loading } = useQuery(Years, { fetchPolicy: 'network-only' });
  const years = data?.academicYears ?? [];

  return (
    <PageContainer
      content="The current year decides which classes students are listed in. Fees and exams belong to terms."
      extra={
        <ModalForm
          title="New academic year"
          trigger={
            <Button type="primary" icon={<PlusOutlined />}>
              New year
            </Button>
          }
          modalProps={{ destroyOnHidden: true }}
          onFinish={async (v) => {
            const ok = await runMutation(
              CreateYear,
              { input: { name: v.name, startsOn: v.range[0], endsOn: v.range[1], current: !!v.current } },
              'Year created',
            );
            refetch();
            return !!ok;
          }}
        >
          <ProFormText name="name" label="Name" placeholder="e.g. 2027" rules={[{ required: true }]} />
          <ProFormDateRangePicker name="range" label="Dates" rules={[{ required: true }]} />
          <ProFormSwitch name="current" label="Make this the current year" />
        </ModalForm>
      }
    >
      {years.length === 0 && !loading && <Empty description="No academic years yet" />}
      <Space direction="vertical" style={{ width: '100%' }}>
        {years.map((y) => (
          <ProCard
            key={y.id}
            title={y.name}
            subTitle={`${date(y.startsOn)} – ${date(y.endsOn)}`}
            extra={
              <Space>
                {y.current ? (
                  <Tag color="green">Current year</Tag>
                ) : (
                  <Popconfirm
                    title={`Make ${y.name} the current year?`}
                    description="Student lists will show classes from this year."
                    onConfirm={async () => {
                      await runMutation(SetCurrent, { id: y.id }, 'Current year changed');
                      refetch();
                    }}
                  >
                    <Button size="small">Make current</Button>
                  </Popconfirm>
                )}
                <ModalForm
                  title={`Add a term to ${y.name}`}
                  trigger={<Button size="small">Add term</Button>}
                  modalProps={{ destroyOnHidden: true }}
                  initialValues={{ number: y.terms.length + 1 }}
                  onFinish={async (v) => {
                    const ok = await runMutation(
                      CreateTerm,
                      { input: { academicYearId: y.id, number: v.number, startsOn: v.range[0], endsOn: v.range[1] } },
                      'Term added',
                    );
                    refetch();
                    return !!ok;
                  }}
                >
                  <ProFormDigit name="number" label="Term number" min={1} max={3} rules={[{ required: true }]} />
                  <ProFormDateRangePicker name="range" label="Dates" rules={[{ required: true }]} />
                </ModalForm>
              </Space>
            }
            bordered
          >
            <Table
              rowKey="id"
              size="small"
              pagination={false}
              dataSource={y.terms}
              locale={{ emptyText: 'No terms yet' }}
              columns={[
                { title: 'Term', render: (_, t) => `Term ${t.number}` },
                { title: 'Opens', render: (_, t) => date(t.startsOn) },
                { title: 'Closes', render: (_, t) => date(t.endsOn) },
              ]}
            />
          </ProCard>
        ))}
      </Space>
    </PageContainer>
  );
}
