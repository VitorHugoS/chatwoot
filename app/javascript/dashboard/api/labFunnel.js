/* global axios */
import ApiClient from './ApiClient';

class LabFunnelAPI extends ApiClient {
  constructor() {
    super('lab_funnel', { accountScoped: true });
  }

  getStage({ stage, page = 1 }, options = {}) {
    return axios.get(this.url, {
      params: { stage, page },
      signal: options.signal,
    });
  }

  moveConversation({ conversationId, stage, expectedAssigneeId }) {
    return axios.patch(`${this.url}/${conversationId}/stage`, {
      stage,
      expected_assignee_id: expectedAssigneeId,
    });
  }
}

export default new LabFunnelAPI();
