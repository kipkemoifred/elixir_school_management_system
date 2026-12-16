import { LockOutlined, MailOutlined } from '@ant-design/icons';
import { LoginForm, ProFormText } from '@ant-design/pro-components';
import { Link } from '@umijs/max';
import { Alert } from 'antd';
import { useState } from 'react';
import { signIn } from '@/auth';
import { graphql } from '@/gql';
import { errorText } from '@/utils/api';
import { client } from '@/apollo/client';
import styles from './index.less';

const LoginMutation = graphql(`
  mutation Login($email: String!, $password: String!) {
    login(email: $email, password: $password) {
      accessToken
      refreshToken
      expiresIn
    }
  }
`);

export default function LoginPage() {
  const [error, setError] = useState<string | null>(null);

  return (
    <div className={styles.page}>
      <LoginForm
        title="School MS"
        subTitle="Staff login"
        submitter={{ searchConfig: { submitText: 'Log in' } }}
        onFinish={async (values: { email: string; password: string }) => {
          setError(null);
          try {
            const { data } = await client.mutate({ mutation: LoginMutation, variables: values });
            if (data) signIn(data.login);
          } catch (e) {
            setError(errorText(e));
          }
        }}
      >
        {error && <Alert type="error" showIcon message={error} style={{ marginBottom: 24 }} />}
        <ProFormText
          name="email"
          fieldProps={{ size: 'large', prefix: <MailOutlined />, autoComplete: 'username' }}
          placeholder="Email"
          rules={[{ required: true, message: 'Enter your email' }]}
        />
        <ProFormText.Password
          name="password"
          fieldProps={{ size: 'large', prefix: <LockOutlined />, autoComplete: 'current-password' }}
          placeholder="Password"
          rules={[{ required: true, message: 'Enter your password' }]}
        />
        <div style={{ marginBottom: 24, textAlign: 'right' }}>
          <Link to="/parent/login">Parent? Log in with your phone →</Link>
        </div>
      </LoginForm>
    </div>
  );
}
