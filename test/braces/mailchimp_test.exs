defmodule Braces.MailchimpTest do
  use ExUnit.Case, async: true

  alias Braces.Mailchimp

  doctest Mailchimp

  defp render(merge_tags, data, opts \\ []) do
    source = Mailchimp.convert!(merge_tags, opts)

    {:ok, rendered} =
      Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(source), data,
        helpers: Braces.Handlebars.ConversionHelpers
      )

    assert Mailchimp.render_to_string(merge_tags, data, opts) == {:ok, rendered}
    rendered
  end

  test "merge fields, escaped unless HTML:" do
    data = %{"FNAME" => "Ada <3", "BIO" => "<b>hi</b>", "LIST:COMPANY" => "Acme"}

    assert render("*|FNAME|* *|HTML:BIO|* *|LIST:COMPANY|* *|MISSING|*", data) ==
             "Ada &lt;3 <b>hi</b> Acme "

    assert render("*|FNAME|*", data, escape: false) == "Ada <3"
  end

  test "modifiers" do
    data = %{"FNAME" => "sALLY anne", "Q" => "I love monkeys"}

    assert render(
             "*|UPPER:FNAME|* *|LOWER:FNAME|* *|TITLE:FNAME|* *|URL:Q|* *|UPPER:TITLE:FNAME|*",
             data
           ) ==
             "SALLY ANNE sally anne Sally Anne I+love+monkeys SALLY ANNE"
  end

  test "dates are the current date" do
    year = Integer.to_string(Date.utc_today().year)
    assert render("*|CURRENT_YEAR|* *|DATE:Y|*", %{}) == "#{year} #{year}"
  end

  test "conditions, with comparisons, ELSEIF, ELSE and IFNOT" do
    source = "*|IF:AGE >= 18|*adult*|ELSEIF:AGE>12|*teen*|ELSE:|*child*|END:IF|*"
    assert render(source, %{"AGE" => "36"}) == "adult"
    assert render(source, %{"AGE" => 13}) == "teen"
    assert render(source, %{"AGE" => "9"}) == "child"

    assert render("*|IF:LANG=es|*Hola*|ELSEIF:LANG!=fr|*Hi*|END:IF|*", %{"LANG" => "es"}) ==
             "Hola"

    assert render("*|IF:LANG=es|*Hola*|ELSEIF:LANG!=fr|*Hi*|END:IF|*", %{"LANG" => "fr"}) == ""
    assert render("*|IFNOT:VIP|*join*|ELSE:|*thanks*|END:IF|*", %{"VIP" => ""}) == "join"
    assert render("*|IFNOT:VIP|*join*|ELSE:|*thanks*|END:IF|*", %{"VIP" => "yes"}) == "thanks"
    assert render("*|IF:A|**|IF:B|*both*|END:IF|**|END:IF|*", %{"A" => 1, "B" => 1}) == "both"
  end

  test "a value written as a number converts as a number, and other values as text" do
    assert Braces.convert("*|IF:ORDERS > 1|*x*|END:IF|*", from: :mailchimp, to: :liquid) ==
             {:ok, "{% if ORDERS > 1 %}x{% endif %}"}

    assert Braces.convert("*|IF:PRICE >= 1.5|*x*|END:IF|*", from: :mailchimp, to: :jinja) ==
             {:ok, "{% if PRICE >= 1.5 %}x{% endif %}"}

    assert Braces.convert("*|IF:ZIP = 02134|*x*|END:IF|*", from: :mailchimp, to: :liquid) ==
             {:ok, ~s({% if ZIP == "02134" %}x{% endif %})}

    for data <- [%{"ORDERS" => 10}, %{"ORDERS" => "10"}] do
      assert Braces.Mailchimp.render_to_string("*|IF:ORDERS > 9|*big*|END:IF|*", data) ==
               {:ok, "big"}
    end
  end

  test "keeps the lines around conditions, as Mailchimp does" do
    assert render("<p>\n*|IF:A|*\nyes\n*|END:IF|*\n</p>", %{"A" => "1"}) == "<p>\n\nyes\n\n</p>"
  end

  test "text that isn't a merge tag, and {{, stay as they are" do
    assert render("*|not a tag|* {{x}} \\", %{}) == "*|not a tag|* {{x}} \\"
  end

  test "errors" do
    message = fn source -> source |> Mailchimp.convert() |> elem(1) |> Exception.message() end

    assert message.("a\n*|IF:A|*") == "*|IF:A|* has no *|END:IF|* on line 2, column 0"
    assert message.("*|END:IF|*") == "*|END:IF|* has no *|IF|* to belong to on line 1, column 0"
    assert message.("*|IF:A B|**|END:IF|*") == "*|IF:A B|* isn't a condition on line 1, column 0"

    assert message.("*|INTERESTED:Cat:Group|**|END:INTERESTED|*") ==
             "*|INTERESTED:Cat:Group|* isn't supported on line 1, column 0"

    assert message.("*|IF:A|*a*|ELSE:|*b*|ELSE:|*c*|END:IF|*") ==
             "*|ELSE:|* is followed by another branch on line 1, column 9"

    assert_raise Braces.ParseError, fn -> Mailchimp.convert!("*|IF:A|*") end
  end

  # Every tag of https://mailchimp.com/help/all-the-merge-tags-cheat-sheet/ (December 2026).
  @values ~w[
    ARCHIVE BRAND:LOGO REWARDS REWARDS_TEXT CAMPAIGN_UID MC:TRANSLATE TRANSLATE:en MC_LANGUAGE
    MC_LANGUAGE_LABEL LIST:RECENT LIST:RECENT10 MC:SUBJECT MC:TOC MC:TOC_TEXT MC_PREVIEW_TEXT
    SURVEY FNAME LNAME EMAIL PHONE ADDRESS LIST:NAME LIST:COMPANY LIST:SUBSCRIBERS USER:COMPANY
    MC:DATE UNSUB LIST:DESCRIPTION LIST:ADDRESS_VCARD LIST:ADDRESS_VCARD_HREF ABOUT_LIST LIST:UID
    LIST:URL LIST:ADDRESS LIST:ADDRESSLINE LIST:PHONE LIST:EMAIL ABUSE_EMAIL LIST:SUBSCRIBE
    UPDATE_PROFILE FORWARD OPTIN_DATE OPTIN_DATETIME USER:ADDRESS USER:PHONE USER:URL USER:UID
    ARCHIVE_LINK_SHORT LIST_HOST TWITTER:FULLPROFILE TWITTER:PROFILE TWITTER:PROFILEURL
    TWITTER:TWEETS2 TWITTER:PROFILE:mailchimp TWITTER:TWEET EMAIL_UID UNIQID EVENT:location
    AUTOMATION:TOTALEMAILS AUTOMATION:CURRENTPOSITION AUTOMATION:NEXTPOSITION
    AUTOMATION:PREVIOUSPOSITION AUTOMATION:NEXTSUBJECT AUTOMATION:PREVIOUSSUBJECT
    AUTOMATION:WORKFLOWREMOVEURL AUTOMATION:WORKFLOWADDURL(abc123)
  ]

  test "every value on Mailchimp's cheat sheet is read from the data by its tag" do
    for tag <- @values do
      assert render("*|#{tag}|*", %{tag => "<v>"}) == "&lt;v&gt;", tag
    end

    assert render("*|HTML:LIST_ADDRESS_HTML|* *|HTML:USER_ADDRESS_HTML|*", %{
             "LIST_ADDRESS_HTML" => "<p>a</p>",
             "USER_ADDRESS_HTML" => "<p>b</p>"
           }) == "<p>a</p> <p>b</p>"
  end

  test "the cheat sheet's dates" do
    today = Date.utc_today()

    assert render("*|CURRENT_YEAR|*|*|DATE:Y-m-d|*", %{}) ==
             "#{today.year}|#{Date.to_iso8601(today)}"
  end

  test "automation positions in the formats Mailchimp writes them" do
    data = %{"AUTOMATION:CURRENTPOSITION" => 3, "AUTOMATION:TOTALEMAILS" => 21}

    assert render(
             "*|AUTOMATION:CURRENTPOSITION(DIGIT)|* *|AUTOMATION:CURRENTPOSITION(DIGITORDINAL)|* " <>
               "*|AUTOMATION:CURRENTPOSITION(TEXT)|* *|AUTOMATION:CURRENTPOSITION(TEXTORDINAL)|* " <>
               "*|AUTOMATION:TOTALEMAILS(TEXTORDINAL)|* *|AUTOMATION:TOTALEMAILS(DIGITORDINAL)|*",
             data
           ) == "3 3rd three third twenty-first 21st"
  end

  test "the cheat sheet's tags that need Mailchimp's own content aren't supported" do
    for tag <- [
          "*|POLL:RATING:5|*",
          "*|DISCOUNT_CODE:[$store_id=1, $rule_id=2, $code_id=3]|*",
          "*|TWITTER:TWEET [$text=my custom text here]|*",
          "*|INTERESTED:Cat:Group|*",
          "*|RSSITEMS:|*",
          "*|FEEDBLOCK:https://example.com/feed|*",
          "*|UNSUB:https://example.com/bye|*"
        ] do
      assert {:error, %Braces.ParseError{description: description}} = Mailchimp.convert(tag)
      assert description =~ "isn't supported", tag
    end
  end
end
