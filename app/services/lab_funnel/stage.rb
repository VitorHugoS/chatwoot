module LabFunnel
  class Stage
    STAGES = {
      'autoatendimento' => { title: 'Autoatendimento', label: 'autoatendimento', status: 'pending', assignment: :preserve },
      'retorno-pendente' => { title: 'Retorno pendente', label: 'retorno-pendente', status: 'open', assignment: :operations },
      'aguardando-atendimento' => { title: 'Aguardando atendimento', label: 'aguardando-atendimento', status: 'open', assignment: :operations },
      'em-atendimento' => { title: 'Em atendimento', label: 'em-atendimento', status: 'open', assignment: :agent },
      'orcamento-enviado' => { title: 'Orçamento enviado', label: 'orcamento-enviado', status: 'snoozed', assignment: :clear_agent },
      'recuperacao-lead' => { title: 'Recuperação de lead', label: 'recuperacao-lead', status: 'open', assignment: :operations },
    }.freeze

    LABELS = STAGES.keys.freeze
    OPERATIONS_TEAM = 'Operações'.freeze

    def self.ensure_labels!(account)
      LABELS.each do |title|
        Label.create_or_find_by!(account: account, title: title)
      end
    end

    def initialize(conversation:, stage:, actor:, expected_assignee_id:)
      @conversation = conversation
      @stage = STAGES[stage]
      @actor = actor
      @expected_assignee_id = expected_assignee_id
    end

    def perform
      raise ArgumentError, 'Unknown funnel stage' unless @stage

      self.class.ensure_labels!(@conversation.account)

      @conversation.with_lock do
        verify_assignment_snapshot!
        assign_stage_fields
        @conversation.label_list = (@conversation.label_list - LABELS + [@stage[:label]]).uniq
        @conversation.status = @stage[:status]
        @conversation.save!
      end

      @conversation
    end

    private

    def verify_assignment_snapshot!
      current_assignee_id = @conversation.assignee_id
      expected_id = @expected_assignee_id.presence&.to_i
      return if current_assignee_id == expected_id

      raise ActiveRecord::StaleObjectError.new(@conversation, 'stage_transition')
    end

    def assign_stage_fields
      return if @stage[:assignment] == :preserve

      ensure_automatic_assignment_is_disabled!
      case @stage[:assignment]
      when :operations
        team = @conversation.account.teams.find_by!(name: OPERATIONS_TEAM)
        raise ArgumentError, 'Disable automatic assignment for Operações before using the funnel' if team.allow_auto_assign?

        @conversation.team = team
        clear_individual_assignment
      when :agent
        team = @conversation.account.teams.find_by!(name: OPERATIONS_TEAM)
        assignee = @actor.agent? ? @actor : @conversation.assignee
        unless assignee && team.members.exists?(id: assignee.id)
          raise ArgumentError, 'Assign an Operações agent before moving to Em atendimento'
        end

        @conversation.team = team
        @conversation.assignee = assignee
      when :clear_agent
        @conversation.assignee = nil
        @conversation.assignee_agent_bot = nil
        @conversation.ai_assignee = nil
      end
    end

    def ensure_automatic_assignment_is_disabled!
      return unless @conversation.inbox.enable_auto_assignment?

      raise ArgumentError, 'Disable inbox automatic assignment before using the funnel'
    end

    def clear_individual_assignment
      @conversation.assignee = nil
      @conversation.assignee_agent_bot = nil
      @conversation.ai_assignee = nil
    end
  end
end
