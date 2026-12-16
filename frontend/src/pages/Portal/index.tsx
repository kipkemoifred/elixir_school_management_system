import { PageContainer, ProCard } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { history } from '@umijs/max';
import { Empty, Statistic } from 'antd';
import { graphql } from '@/gql';
import { balanceColor, money } from '@/utils/format';

const MyChildren = graphql(`
  query MyChildren {
    myChildren {
      id
      fullName
      admissionNo
      balanceCents
      currentStream {
        name
      }
    }
  }
`);

export default function PortalPage() {
  const { data, loading } = useQuery(MyChildren, { fetchPolicy: 'network-only' });
  const children = data?.myChildren ?? [];

  return (
    <PageContainer title="My children" loading={loading && !data}>
      {children.length === 0 && !loading && <Empty description="No children are linked to your phone number at this school." />}
      <ProCard gutter={[16, 16]} wrap ghost>
        {children.map((c) => (
          <ProCard
            key={c.id}
            colSpan={{ xs: 24, md: 12, lg: 8 }}
            title={c.fullName}
            subTitle={`${c.admissionNo} · ${c.currentStream?.name ?? ''}`}
            hoverable
            bordered
            onClick={() => history.push(`/portal/child/${c.id}`)}
          >
            <Statistic
              title={(c.balanceCents ?? 0) > 0 ? 'Fee balance' : 'Fees'}
              value={(c.balanceCents ?? 0) > 0 ? money(c.balanceCents) : 'Fully paid'}
              valueStyle={{ color: balanceColor(c.balanceCents) }}
            />
          </ProCard>
        ))}
      </ProCard>
    </PageContainer>
  );
}
