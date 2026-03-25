<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">

	<xsl:template match="ReportData">
		<html>
			<head>
				<style>
					body {
					font-family: Arial, sans-serif;
					margin: 20px;
					}
					table {
					border-collapse: collapse;
					width: 50%;
					margin-bottom: 20px;
					}
					th, td {
					border: 1px solid black;
					padding: 8px;
					text-align: left;
					}
					th {
					background-color: #f2f2f2;
					}
					.test-container {
					margin-left: 20px;
					padding: 10px;
					border: 1px solid #ccc;
					border-radius: 5px;
					}
				</style>
			</head>
			<body>
				<h1>
					Report ID: <xsl:value-of select="ReportID"/>
				</h1>

				<h3>Test Results:</h3>
				<table>
					<tr>
						<th>Total</th>
						<th>Passed</th>
						<th>Failed</th>
					</tr>
					<tr>
						<td>
							<xsl:value-of select="NumberOfTests"/>
						</td>
						<td>
							<xsl:value-of select="NumberOfPasses"/>
						</td>
						<td>
							<xsl:value-of select="NumberOfFailures"/>
						</td>
					</tr>
				</table>

				<h3>
					Duration: <xsl:value-of select="Duration"/> milliseconds
				</h3>

				<hr/>

				<div class="test-container">
					<xsl:apply-templates select="TestResults"/>
				</div>
			</body>
		</html>
	</xsl:template>

	<xsl:template match="TestData">
		<div class="test-container">
			<h4>
				Test Name: <xsl:value-of select="TestID"/>
			</h4>
			<h4>
				Test Duration: <xsl:value-of select="Duration"/> milliseconds
			</h4>
			<h4>
				Test Result: <xsl:value-of select="Success"/>
			</h4>

			<div class="test-container">
				<xsl:apply-templates select="StepResults"/>
			</div>
		</div>
	</xsl:template>

	<xsl:template match="StepData">
		<xsl:variable name="bgColor">
			<xsl:choose>
				<xsl:when test="Success = 'true'">green</xsl:when>
				<xsl:otherwise>red</xsl:otherwise>
			</xsl:choose>
		</xsl:variable>

		<div>
			<xsl:attribute name="style">
				background-color: <xsl:value-of select="$bgColor"/>;
				padding: 10px;
				border-radius: 5px;
				color: white;
				margin-bottom: 10px;
			</xsl:attribute>

			<p>
				Action: <xsl:value-of select="Action"/>
			</p>
			<p>
				Result: <xsl:value-of select="Success"/>
			</p>

			<p>
				Output Logs:
				<xsl:choose>
					<xsl:when test="normalize-space(OutputLogs)=''">N/A</xsl:when>
					<xsl:otherwise>
						<xsl:value-of select="OutputLogs"/>
					</xsl:otherwise>
				</xsl:choose>
			</p>

			<p>
				Error Logs:
				<xsl:choose>
					<xsl:when test="normalize-space(ErrorLogs)=''">N/A</xsl:when>
					<xsl:otherwise>
						<xsl:value-of select="ErrorLogs"/>
					</xsl:otherwise>
				</xsl:choose>
			</p>
		</div>
	</xsl:template>


</xsl:stylesheet>
