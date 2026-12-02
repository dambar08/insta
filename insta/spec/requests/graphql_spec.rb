require "rails_helper"

RSpec.describe "GraphQL", type: :request do
  let(:query) { "{ testField }" }

  def post_query(variables: nil)
    params = { query: query }
    params[:variables] = variables unless variables == :omitted
    post "/graphql", params: params
  end

  it "accepts variables encoded as a JSON string" do
    post_query(variables: "{}")

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("data" => { "testField" => "Hello World!" })
  end

  it "accepts variables as a hash" do
    post_query(variables: {})

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("data" => { "testField" => "Hello World!" })
  end

  it "accepts variables as request parameters" do
    post "/graphql", params: { query: query, variables: { unused: true } }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("data" => { "testField" => "Hello World!" })
  end

  it "accepts an empty variables string" do
    post_query(variables: "")

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("data" => { "testField" => "Hello World!" })
  end

  it "accepts an omitted variables parameter" do
    post_query(variables: :omitted)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("data" => { "testField" => "Hello World!" })
  end

  it "rejects malformed JSON variables" do
    post_query(variables: "{invalid")

    expect(response).to have_http_status(:internal_server_error)
  end
end