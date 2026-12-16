import { LogoutOutlined, SwapOutlined } from '@ant-design/icons';
import { useModel } from '@umijs/max';
import { Dropdown } from 'antd';
import type { MenuProps } from 'antd';
import { client } from '@/apollo/client';
import { clearTokens, getTokens, signIn } from '@/auth';
import { graphql } from '@/gql';
import { runMutation } from '@/utils/api';

const LogoutMutation = graphql(`
  mutation Logout($refreshToken: String!) {
    logout(refreshToken: $refreshToken)
  }
`);

const SwitchSchoolMutation = graphql(`
  mutation SwitchSchool($membershipId: ID!) {
    switchSchool(membershipId: $membershipId) {
      accessToken
      refreshToken
      expiresIn
    }
  }
`);

const ROLE_LABELS: Record<string, string> = {
  school_admin: 'Admin',
  bursar: 'Bursar',
  teacher: 'Teacher',
  parent: 'Parent',
};

export default function AccountMenu({ children }: { children: React.ReactNode }) {
  const { initialState } = useModel('@@initialState');
  const me = initialState?.me;
  const isParent = me?.role === 'parent';

  const logout = async () => {
    const tokens = getTokens();
    if (tokens) await runMutation(LogoutMutation, { refreshToken: tokens.refreshToken });
    clearTokens();
    await client.clearStore();
    window.location.href = isParent ? '/parent/login' : '/login';
  };

  const switchTo = async (membershipId: string) => {
    const data = await runMutation(SwitchSchoolMutation, { membershipId });
    if (data) signIn(data.switchSchool);
  };

  const items: MenuProps['items'] = [
    ...(me && me.memberships.length > 1
      ? me.memberships.map((m) => ({
          key: m.id,
          icon: <SwapOutlined />,
          label: `${m.school.name} · ${ROLE_LABELS[m.role] ?? m.role}`,
          onClick: () => switchTo(m.id),
        }))
      : []),
    { key: 'logout', icon: <LogoutOutlined />, label: 'Log out', onClick: logout },
  ];

  return <Dropdown menu={{ items }}>{children}</Dropdown>;
}
