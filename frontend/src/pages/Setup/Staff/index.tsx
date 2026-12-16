import { PlusOutlined } from '@ant-design/icons';
import { ModalForm, PageContainer, ProCard, ProFormSelect, ProFormText } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { useModel } from '@umijs/max';
import { Button, Popconfirm, Table, Tag } from 'antd';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';

const Staff = graphql(`
  query Staff {
    staff {
      id
      role
      active
      user {
        id
        name
        email
        phone
      }
    }
  }
`);

const CreateStaff = graphql(`
  mutation CreateStaff($input: StaffInput!) {
    createStaff(input: $input) {
      id
    }
  }
`);

const Deactivate = graphql(`
  mutation DeactivateStaff($id: ID!) {
    deactivateStaff(id: $id) {
      id
    }
  }
`);

const ROLES = [
  { value: 'school_admin', label: 'Admin — everything' },
  { value: 'bursar', label: 'Bursar — fees, payments, M-Pesa, SMS' },
  { value: 'teacher', label: 'Teacher — marks for assigned classes' },
];

export default function StaffPage() {
  const { initialState } = useModel('@@initialState');
  const { data, refetch, loading } = useQuery(Staff, { fetchPolicy: 'network-only' });

  return (
    <PageContainer
      content="Staff log in with email and password. Give each person only the role they need."
      extra={
        <ModalForm
          title="Add staff member"
          trigger={
            <Button type="primary" icon={<PlusOutlined />}>
              Add staff
            </Button>
          }
          modalProps={{ destroyOnHidden: true }}
          initialValues={{ role: 'teacher' }}
          onFinish={async (v) => {
            const ok = await runMutation(
              CreateStaff,
              { input: { name: v.name, email: v.email, phone: v.phone || null, password: v.password, role: v.role } },
              'Staff member added. Share the password with them privately.',
            );
            refetch();
            return !!ok;
          }}
        >
          <ProFormText name="name" label="Full name" rules={[{ required: true }]} />
          <ProFormText name="email" label="Email" rules={[{ required: true, type: 'email' }]} />
          <ProFormText name="phone" label="Phone" />
          <ProFormText.Password name="password" label="Initial password" rules={[{ required: true, min: 8 }]} />
          <ProFormSelect name="role" label="Role" options={ROLES} rules={[{ required: true }]} />
        </ModalForm>
      }
    >
      <ProCard>
        <Table
          rowKey="id"
          loading={loading}
          dataSource={data?.staff ?? []}
          columns={[
            { title: 'Name', render: (_, m) => m.user.name },
            { title: 'Email', render: (_, m) => m.user.email },
            { title: 'Phone', render: (_, m) => m.user.phone ?? '—' },
            { title: 'Role', render: (_, m) => <Tag>{ROLES.find((r) => r.value === m.role)?.label.split(' —')[0] ?? m.role}</Tag> },
            { title: 'Status', render: (_, m) => (m.active ? <Tag color="green">Active</Tag> : <Tag>Deactivated</Tag>) },
            {
              title: '',
              render: (_, m) =>
                m.active &&
                m.user.id !== initialState?.me?.user.id && (
                  <Popconfirm
                    title={`Remove ${m.user.name}'s access?`}
                    onConfirm={async () => {
                      await runMutation(Deactivate, { id: m.id }, 'Access removed');
                      refetch();
                    }}
                  >
                    <a>Deactivate</a>
                  </Popconfirm>
                ),
            },
          ]}
        />
      </ProCard>
    </PageContainer>
  );
}
