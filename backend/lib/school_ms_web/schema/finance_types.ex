defmodule SchoolMsWeb.Schema.FinanceTypes do
  @moduledoc "Fees, invoices, payments, ledger, arrears, M-Pesa and SMS."
  use Absinthe.Schema.Notation

  import SchoolMsWeb.Schema.Helpers, only: [assoc: 1]

  alias SchoolMsWeb.Middleware.Authorize
  alias SchoolMsWeb.Resolvers.Finance, as: R

  object :fee_item do
    field :id, non_null(:id)
    field :name, non_null(:string)
  end

  object :fee_line do
    field :id, non_null(:id)
    field :amount_cents, non_null(:cents)
    field :grade_level, non_null(:grade_level), resolve: assoc(:grade_level)
    field :fee_item, non_null(:fee_item), resolve: assoc(:fee_item)
  end

  input_object :fee_line_input do
    field :term_id, non_null(:id)
    field :grade_level_id, non_null(:id)
    field :fee_item_id, non_null(:id)
    @desc "0 removes the line"
    field :amount_cents, non_null(:cents)
  end

  object :invoice_line do
    field :id, non_null(:id)
    field :description, non_null(:string)
    field :amount_cents, non_null(:cents)
  end

  object :invoice do
    field :id, non_null(:id)
    field :number, non_null(:string)
    field :total_cents, non_null(:cents)
    field :issued_on, non_null(:date)
    field :term, non_null(:term), resolve: &R.term_of_invoice/3
    field :lines, non_null(list_of(non_null(:invoice_line))), resolve: assoc(:lines)
  end

  object :invoice_run do
    field :created, non_null(:integer)
    field :skipped, non_null(:integer)
    field :total_cents, non_null(:cents)
  end

  object :payment do
    field :id, non_null(:id)
    field :amount_cents, non_null(:cents)
    field :method, non_null(:string)
    field :source, non_null(:string)
    field :reference, non_null(:string)
    field :paid_at, non_null(:datetime)
    field :payer_name, :string
    field :payer_phone, :string
    field :student, non_null(:student), resolve: assoc(:student)
    field :recorded_by, :user, resolve: assoc(:recorded_by)
  end

  object :payment_page do
    field :entries, non_null(list_of(non_null(:payment)))
    field :total, non_null(:integer)
  end

  input_object :payment_input do
    field :student_id, non_null(:id)
    field :amount_cents, non_null(:cents)
    @desc "mpesa, bank, cash or cheque"
    field :method, non_null(:string)
    @desc "Bank slip / cheque / M-Pesa code. Generated for cash if empty."
    field :reference, :string
    field :paid_at, :datetime
    field :payer_name, :string
    field :payer_phone, :string
  end

  input_object :adjustment_input do
    field :student_id, non_null(:id)
    @desc "Negative for a discount/waiver/bursary, positive for an extra charge"
    field :amount_cents, non_null(:cents)
    field :description, non_null(:string)
  end

  object :ledger_entry do
    field :id, non_null(:id)
    @desc "opening_balance, invoice, payment or adjustment"
    field :kind, non_null(:string)
    field :amount_cents, non_null(:cents)
    field :description, non_null(:string)
    field :occurred_at, non_null(:datetime)
    @desc "Running balance after this entry"
    field :balance_cents, non_null(:cents)
  end

  object :arrears_row do
    field :student, non_null(:student)
    field :stream, :stream
    field :balance_cents, non_null(:cents)
    field :contact, :guardian
  end

  object :collection do
    field :method, non_null(:string)
    field :total_cents, non_null(:cents)
    field :count, non_null(:integer)
  end

  object :mpesa_transaction do
    field :id, non_null(:id)
    field :trans_id, non_null(:string)
    @desc "The account number the payer typed"
    field :bill_ref, :string
    field :amount_cents, non_null(:cents)
    field :msisdn, :string
    field :payer_name, :string
    field :trans_time, :datetime
    @desc "matched, unmatched or resolved"
    field :status, non_null(:string)
    field :inserted_at, non_null(:datetime)
  end

  input_object :simulate_payment_input do
    @desc "Account number as the parent would type it (admission no.)"
    field :account, non_null(:string)
    field :amount_cents, non_null(:cents)
    field :phone, :string
    field :payer_name, :string
  end

  object :simulated_payment do
    field :trans_id, non_null(:string)
    field :status, non_null(:string)
  end

  object :sms_message do
    field :id, non_null(:id)
    field :to, non_null(:string)
    field :body, non_null(:string)
    field :kind, non_null(:string)
    field :status, non_null(:string)
    field :provider_id, :string
    field :error, :string
    field :sent_at, :datetime
    field :inserted_at, non_null(:datetime)
  end

  object :sms_page do
    field :entries, non_null(list_of(non_null(:sms_message)))
    field :total, non_null(:integer)
  end

  object :finance_queries do
    field :fee_items, non_null(list_of(non_null(:fee_item))) do
      middleware Authorize, :finance_read
      resolve &R.fee_items/3
    end

    field :fee_structure, non_null(list_of(non_null(:fee_line))) do
      arg :term_id, non_null(:id)
      middleware Authorize, :finance_read
      resolve &R.fee_structure/3
    end

    field :invoices, non_null(list_of(non_null(:invoice))) do
      arg :student_id, non_null(:id)
      middleware Authorize, :finance_read
      resolve &R.invoices/3
    end

    field :statement, non_null(list_of(non_null(:ledger_entry))) do
      arg :student_id, non_null(:id)
      middleware Authorize, :finance_read
      resolve &R.statement/3
    end

    field :payments, non_null(:payment_page) do
      arg :search, :string
      arg :method, :string
      arg :page, :integer
      arg :page_size, :integer
      middleware Authorize, :finance_read
      resolve &R.payments/3
    end

    field :arrears, non_null(list_of(non_null(:arrears_row))) do
      arg :stream_id, :id
      arg :min_balance_cents, :cents
      middleware Authorize, :finance_read
      resolve &R.arrears/3
    end

    @desc "Money received on a day (Kenya time), by method. Defaults to today."
    field :collections, non_null(list_of(non_null(:collection))) do
      arg :date, :date
      middleware Authorize, :finance_read
      resolve &R.collections/3
    end

    field :mpesa_transactions, non_null(list_of(non_null(:mpesa_transaction))) do
      arg :status, :string
      middleware Authorize, :mpesa_manage
      resolve &R.mpesa_transactions/3
    end

    field :sms_messages, non_null(:sms_page) do
      arg :kind, :string
      arg :page, :integer
      arg :page_size, :integer
      middleware Authorize, :sms_read
      resolve &R.sms_messages/3
    end
  end

  object :finance_mutations do
    field :create_fee_item, non_null(:fee_item) do
      arg :name, non_null(:string)
      middleware Authorize, :finance_manage
      resolve &R.create_fee_item/3
    end

    field :set_fee_line, non_null(list_of(non_null(:fee_line))) do
      arg :input, non_null(:fee_line_input)
      middleware Authorize, :finance_manage
      resolve &R.set_fee_line/3
    end

    @desc "Invoices every enrolled student for the term. Safe to re-run."
    field :generate_invoices, non_null(:invoice_run) do
      arg :term_id, non_null(:id)
      middleware Authorize, :finance_manage
      resolve &R.generate_invoices/3
    end

    field :record_payment, non_null(:payment) do
      arg :input, non_null(:payment_input)
      middleware Authorize, :finance_manage
      resolve &R.record_payment/3
    end

    field :add_adjustment, non_null(:boolean) do
      arg :input, non_null(:adjustment_input)
      middleware Authorize, :finance_manage
      resolve &R.add_adjustment/3
    end

    @desc "SMS every guardian in the arrears list. Returns how many were queued."
    field :send_fee_reminders, non_null(:integer) do
      arg :stream_id, :id
      arg :min_balance_cents, :cents
      middleware Authorize, :sms_send
      resolve &R.send_reminders/3
    end

    field :resolve_mpesa_transaction, non_null(:payment) do
      arg :id, non_null(:id)
      arg :student_id, non_null(:id)
      middleware Authorize, :mpesa_manage
      resolve &R.resolve_mpesa/3
    end

    @desc "Dev/pilot only: fakes a Paybill payment through the real callback code"
    field :simulate_mpesa_payment, non_null(:simulated_payment) do
      arg :input, non_null(:simulate_payment_input)
      middleware Authorize, :mpesa_manage
      resolve &R.simulate_mpesa/3
    end
  end
end
