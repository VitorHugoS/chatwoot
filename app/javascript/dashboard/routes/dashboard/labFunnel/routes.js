import { frontendURL } from 'dashboard/helper/URLHelper';
import {
  ROLES,
  CONVERSATION_PERMISSIONS,
} from 'dashboard/constants/permissions.js';
import LabFunnel from './LabFunnel.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/lab-funnel'),
    name: 'lab_funnel',
    component: LabFunnel,
    meta: {
      permissions: [...ROLES, ...CONVERSATION_PERMISSIONS],
    },
  },
];
