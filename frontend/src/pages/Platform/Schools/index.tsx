import { PlusOutlined } from '@ant-design/icons';
import { ModalForm, PageContainer, ProCard, ProFormText } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { Button, Table, Typography } from 'antd';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';

const Schools = graphql(`
  query PlatformSchools {
    schools {
      id
      name
      code
      county
      phone
      paybill
    }
  }
`);

const CreateSchool = graphql(`
  mutation CreateSchool($input: CreateSchoolInput!) {
    createSchool(input: $input) {
      id
    }
  }
`);

export default function SchoolsPage() {
  const { data, refetch, loading } = useQuery(Schools, { fetchPolicy: 'network-only' });

  return (
    <PageContainer
      title="Schools on the platform"
      content="Onboard a school and its first admin. The admin then sets up years, classes, staff and fees."
      extra={
        <ModalForm
          title="Onboard a school"
          trigger={
            <Button type="primary" icon={<PlusOutlined />}>
              New school
            </Button>
          }
          modalProps={{ destroyOnHidden: true }}
          onFinish={async (v) => {
            const ok = await runMutation(
              CreateSchool,
              {
                input: {
                  name: v.name,
                  code: v.code,
                  county: v.county || null,
                  phone: v.phone || null,
                  paybill: v.paybill || null,
                  admin: { name: v.adminName, email: v.adminEmail, password: v.adminPassword },
                },
              },
              'School created',
            );
            refetch();
            return !!ok;
          }}
        >
          <ProFormText name="name" label="School name" rules={[{ required: true }]} />
          <ProFormText name="code" label="Short code" placeholder="e.g. SUNRISE" rules={[{ required: true }]} />
          <ProFormText name="county" label="County" />
          <ProFormText name="phone" label="Phone" />
          <ProFormText name="paybill" label="M-Pesa Paybill" />
          <Typography.Title level={5}>First admin</Typography.Title>
          <ProFormText name="adminName" label="Name" rules={[{ required: true }]} />
          <ProFormText name="adminEmail" label="Email" rules={[{ required: true, type: 'email' }]} />
          <ProFormText.Password name="adminPassword" label="Initial password" rules={[{ required: true, min: 8 }]} />
        </ModalForm>
      }
    >
      <ProCard>
        <Table
          rowKey="id"
          loading={loading}
          dataSource={data?.schools ?? []}
          columns={[
            { title: 'School', dataIndex: 'name' },
            { title: 'Code', dataIndex: 'code' },
            { title: 'County', dataIndex: 'county' },
            { title: 'Phone', dataIndex: 'phone' },
            { title: 'Paybill', dataIndex: 'paybill' },
          ]}
        />
      </ProCard>
    </PageContainer>
  );
}
