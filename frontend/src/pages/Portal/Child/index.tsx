import { PrinterOutlined } from '@ant-design/icons';
import { PageContainer, ProCard } from '@ant-design/pro-components';
import { useQuery } from '@apollo/client/react';
import { history, Link, useParams } from '@umijs/max';
import { Alert, Button, Space, Statistic, Tabs, Typography } from 'antd';
import ResultsHistory from '@/components/ResultsHistory';
import Statement from '@/components/Statement';
import { graphql } from '@/gql';
import { balanceColor, money } from '@/utils/format';

const ChildOverview = graphql(`
  query ChildOverview($id: ID!) {
    childOverview(studentId: $id) {
      balanceCents
      resultsWithheld
      school {
        name
        paybill
      }
      student {
        id
        fullName
        admissionNo
        currentStream {
          name
        }
      }
      statement {
        id
        kind
        amountCents
        description
        occurredAt
        balanceCents
      }
      reportCards {
        id
        mean
        meanGrade
        position
        outOf
        exam {
          name
          status
          term {
            label
          }
        }
        stream {
          name
        }
      }
    }
  }
`);

export default function ChildPage() {
  const { id = '' } = useParams();
  const { data, loading, error } = useQuery(ChildOverview, { variables: { id }, fetchPolicy: 'network-only' });
  const o = data?.childOverview;

  if (error) return <PageContainer><Alert type="error" message={error.message} /></PageContainer>;

  return (
    <PageContainer
      loading={loading && !o}
      title={o?.student.fullName}
      subTitle={o ? `${o.student.admissionNo} · ${o.student.currentStream?.name ?? ''}` : undefined}
      onBack={() => history.back()}
    >
      {o && (
        <Space direction="vertical" style={{ width: '100%' }} size="middle">
          <ProCard bordered>
            <Statistic
              title="Fee balance"
              value={o.balanceCents > 0 ? money(o.balanceCents) : o.balanceCents < 0 ? `Credit ${money(-o.balanceCents)}` : 'Fully paid'}
              valueStyle={{ color: balanceColor(o.balanceCents) }}
            />
            {o.balanceCents > 0 && o.school.paybill && (
              <Typography.Paragraph style={{ marginTop: 12, marginBottom: 0 }}>
                Pay with M-Pesa: <b>Lipa na M-Pesa → Paybill {o.school.paybill}</b>, Account number{' '}
                <Typography.Text strong copyable>
                  {o.student.admissionNo}
                </Typography.Text>
                . You will get an SMS receipt.
              </Typography.Paragraph>
            )}
          </ProCard>
          <Tabs
            items={[
              {
                key: 'results',
                label: 'Results',
                children: (
                  <ProCard>
                    {o.resultsWithheld ? (
                      <Alert
                        type="warning"
                        showIcon
                        message="Results are available"
                        description="The school shares report cards once the fee balance is cleared. Pay via M-Pesa above, then refresh this page."
                      />
                    ) : (
                      <ResultsHistory cards={o.reportCards} />
                    )}
                  </ProCard>
                ),
              },
              {
                key: 'fees',
                label: 'Fee statement',
                children: (
                  <ProCard
                    extra={
                      <Link to={`/print/statement/${o.student.id}`} target="_blank">
                        <Button icon={<PrinterOutlined />}>Print</Button>
                      </Link>
                    }
                  >
                    <Statement entries={o.statement} />
                  </ProCard>
                ),
              },
            ]}
          />
        </Space>
      )}
    </PageContainer>
  );
}
