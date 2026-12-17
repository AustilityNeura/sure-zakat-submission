class CreateZakatPayments < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_payments, id: :uuid do |t|
      t.references :user, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.date :assessment_date, null: false
      t.string :currency, null: false
      t.date :paid_on, null: false
      t.decimal :amount, precision: 24, scale: 8, null: false
      t.uuid :request_id, null: false
      t.timestamps

      t.index %i[user_id assessment_date currency], name: "index_zakat_payments_on_user_date_and_currency"
      t.index %i[user_id request_id], unique: true
      t.check_constraint "amount > 0", name: "chk_zakat_payments_amount_positive"
    end
  end
end
