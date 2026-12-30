class CreateIssueReads < ActiveRecord::Migration[7.2]
  def change
    create_table :issue_reads do |t|
      t.references :user, null: false
      t.references :issue, null: false
      t.datetime :read_date
      t.timestamps
    end

    add_index :issue_reads, [:user_id, :issue_id], unique: true
    add_index :issue_reads, [:issue_id, :user_id]
  end
end
