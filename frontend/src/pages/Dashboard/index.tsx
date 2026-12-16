import { useQuery } from '@apollo/client/react';
import { PageContainer, ProCard, StatisticCard } from '@ant-design/pro-components';
import { Link, useAccess, useModel } from '@umijs/max';
import { Alert, Button, List, Space, Tag } from 'antd';
import { graphql } from '@/gql';
import { money } from '@/utils/format';

const FinanceSummary = graphql(`
  query FinanceSummary {
    collections {
      method
      totalCents
      count
    }
    arrears {
      balanceCents
    }
    mpesaTransactions(status: "unmatched") {
      id
    }
    currentTerm {
      label
    }
  }
`);

const MyClasses = graphql(`
  query MyClasses {
    teachingAssignments(mine: true) {
      id
      stream {
        id
        name
      }
      subject {
        id
        name
      }
    }
    exams {
      id
      name
      status
      term {
        label
      }
    }
  }
`);

export default function DashboardPage() {
  const access = useAccess();
  const { initialState } = useModel('@@initialState');
  const finance = useQuery(FinanceSummary, { skip: !access.canFinance });
  const isTeacher = access.canMarks && !access.canManageExams;
  const classes = useQuery(MyClasses, { skip: !isTeacher });

  const collected = finance.data?.collections ?? [];
  const totalToday = collected.reduce((sum, c) => sum + c.totalCents, 0);
  const arrears = finance.data?.arrears ?? [];
  const totalArrears = arrears.reduce((sum, a) => sum + a.balanceCents, 0);
  const unmatched = finance.data?.mpesaTransactions.length ?? 0;
  const draftExams = (classes.data?.exams ?? []).filter((e) => e.status === 'draft');

  return (
    <PageContainer
      title={`Welcome, ${initialState?.me?.user.name ?? ''}`}
      subTitle={finance.data?.currentTerm?.label}
    >
      {access.canFinance && (
        <>
          {unmatched > 0 && access.canMpesa && (
            <Alert
              type="warning"
              showIcon
              style={{ marginBottom: 16 }}
              message={`${unmatched} M-Pesa payment(s) could not be matched to a student`}
              action={<Link to="/finance/mpesa">Assign now</Link>}
            />
          )}
          <StatisticCard.Group direction="row" loading={finance.loading && !finance.data}>
            <StatisticCard
              statistic={{
                title: 'Collected today',
                value: money(totalToday),
                description: (
                  <Space wrap>
                    {collected.map((c) => (
                      <Tag key={c.method}>
                        {c.method.toUpperCase()} {money(c.totalCents)} ({c.count})
                      </Tag>
                    ))}
                  </Space>
                ),
              }}
            />
            <StatisticCard
              statistic={{
                title: 'Total fee arrears',
                value: money(totalArrears),
                description: `${arrears.length} students owe fees`,
              }}
            />
            <StatisticCard
              statistic={{ title: 'Unmatched M-Pesa', value: unmatched, status: unmatched ? 'warning' : 'success' }}
            />
          </StatisticCard.Group>
          <Space style={{ marginTop: 16 }} wrap>
            {access.canManageFinance && (
              <Link to="/finance/payments">
                <Button type="primary">Record a payment</Button>
              </Link>
            )}
            <Link to="/finance/arrears">
              <Button>Fee arrears & reminders</Button>
            </Link>
          </Space>
        </>
      )}

      {isTeacher && (
        <ProCard title="My classes" style={{ marginTop: 16 }} loading={classes.loading && !classes.data}>
          <List
            dataSource={classes.data?.teachingAssignments ?? []}
            locale={{ emptyText: 'No classes assigned yet. Ask the admin to assign you in Setup → Classes.' }}
            renderItem={(a) => (
              <List.Item
                actions={draftExams.map((e) => (
                  <Link key={e.id} to={`/exams/${e.id}?stream=${a.stream.id}&subject=${a.subject.id}`}>
                    Enter {e.name} marks
                  </Link>
                ))}
              >
                {a.stream.name} — {a.subject.name}
              </List.Item>
            )}
          />
        </ProCard>
      )}
    </PageContainer>
  );
}
