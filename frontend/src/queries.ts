// Queries shared by several pages.
import { graphql } from '@/gql';

export const MeQuery = graphql(`
  query Me {
    me {
      role
      permissions
      user {
        id
        name
        email
        phone
        superAdmin
      }
      school {
        id
        name
        code
        paybill
      }
      memberships {
        id
        role
        school {
          id
          name
        }
      }
    }
  }
`);

export const LookupsQuery = graphql(`
  query Lookups {
    streams {
      id
      name
      gradeLevel {
        id
        name
      }
      classTeacher {
        id
        name
      }
    }
    terms {
      id
      label
      startsOn
      endsOn
    }
    subjects {
      id
      code
      name
    }
  }
`);

export const StudentSearchQuery = graphql(`
  query StudentSearch($search: String) {
    students(search: $search, pageSize: 20) {
      entries {
        id
        admissionNo
        fullName
        currentStream {
          name
        }
      }
    }
  }
`);
