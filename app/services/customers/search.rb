# app/services/customers/search.rb
class Customers::Search < ApplicationService
  def initialize(query:)
    @query = query.to_s.strip
  end

  def call
    return Customer.none if @query.blank?

    q = "%#{@query}%"
    Customer.kept.where(
      "full_name ILIKE :q OR document_number ILIKE :q", q: q
    ).order(:full_name).limit(20)
  end
end