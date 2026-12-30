class Api::V1::Accounts::LabFunnelController < Api::V1::Accounts::BaseController
  before_action :conversation, only: [:update_stage]

  def index
    LabFunnel::Stage.ensure_labels!(Current.account)
    stage = LabFunnel::Stage::STAGES[params[:stage]]
    return render json: { error: 'Unknown funnel stage' }, status: :unprocessable_entity unless stage

    conversations = Conversations::PermissionFilterService.new(
      Current.account.conversations,
      Current.user,
      Current.account
    ).perform
    conversations = conversations.tagged_with(stage[:label]).where(status: stage[:status])
                                 .includes(:contact, :inbox, :assignee, :team, :labels)
                                 .order(updated_at: :desc).page(params[:page]).per(40)
    render json: {
      payload: conversations.map { |item| card_payload(item) },
      meta: { count: conversations.total_count, page: conversations.current_page,
              total_pages: conversations.total_pages }
    }
  end

  def update_stage
    unless params.key?(:expected_assignee_id)
      return render json: { error: 'expected_assignee_id is required' }, status: :unprocessable_entity
    end

    LabFunnel::Stage.ensure_labels!(Current.account)
    @conversation = LabFunnel::Stage.new(
      conversation: @conversation,
      stage: params[:stage],
      actor: Current.user,
      expected_assignee_id: params[:expected_assignee_id]
    ).perform

    render json: { payload: card_payload(@conversation) }
  rescue ActiveRecord::StaleObjectError
    render json: { error: 'The conversation assignment changed. Reload before moving it.' }, status: :conflict
  rescue ArgumentError, ActiveRecord::RecordNotFound => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def conversation
    @conversation = Current.account.conversations.find_by!(display_id: params[:conversation_id])
    authorize @conversation, :show?
  end

  def card_payload(item)
    {
      id: item.display_id,
      stage: item.cached_label_list_array.intersection(LabFunnel::Stage::LABELS).first,
      status: item.status,
      labels: item.cached_label_list_array,
      updated_at: item.updated_at,
      assignee_id: item.assignee_id,
      assignee_name: item.assignee&.name,
      team_id: item.team_id,
      team_name: item.team&.name,
      contact_name: item.contact.name,
      inbox_name: item.inbox.name,
    }
  end
end
