import re

filepath = '/home/king-kahtras/Projects/BE_Project/aiup/docs/black book report/AIUP_Black_Book_Report.tex'
with open(filepath, 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Update Use Case Diagram
old_usecase = r"""\subsection{Use Case View}
\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth]{UseCase1.png}
	  \caption{Use Case Diagram: AIUP Workflow}
	  \label{fig:usecase}
	\end{figure}
\end{center}"""

new_usecase = r"""\subsection{Use Case View}
\subsubsection{Underwriter Use Case}
\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth,height=0.45\textheight,keepaspectratio]{UseCase1.png}
	  \caption{Use Case Diagram: Underwriter Workflow}
	  \label{fig:usecase1}
	\end{figure}
\end{center}

\subsubsection{System Admin Use Case}
\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth,height=0.45\textheight,keepaspectratio]{UseCase2.png}
	  \caption{Use Case Diagram: System Admin}
	  \label{fig:usecase2}
	\end{figure}
\end{center}"""

content = content.replace(old_usecase, new_usecase)

# 2. Update DFD Level 0
old_dfd0 = r"""\subsubsection{Level 0 Data Flow Diagram}
The user (Agent) inputs application data into the AIUP System. The System interacts with External APIs and returns a Final PDF Report to the user."""

new_dfd0 = r"""\subsubsection{Level 0 Data Flow Diagram}
The user (Agent) inputs application data into the AIUP System. The System interacts with External APIs and returns a Final PDF Report to the user.
\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth,height=0.4\textheight,keepaspectratio]{DataFlowLevel0.png}
	  \caption{DFD Level 0: AIUP System}
	  \label{fig:dfd0}
	\end{figure}
\end{center}"""

content = content.replace(old_dfd0, new_dfd0)

# 3. Update DFD Level 1
old_dfd1 = r"""\subsubsection{Level 1 Data Flow Diagram}
Data flows from the Flutter UI (Input) $\rightarrow$ FastAPI Router $\rightarrow$ Orchestration Layer (ML inference/API Fetch) $\rightarrow$ SQLite Database (Storage) $\rightarrow$ FastAPI Response $\rightarrow$ Flutter UI (State Update)."""

new_dfd1 = r"""\subsubsection{Level 1 Data Flow Diagram}
Data flows from the Flutter UI (Input) $\rightarrow$ FastAPI Router $\rightarrow$ Orchestration Layer (ML inference/API Fetch) $\rightarrow$ SQLite Database (Storage) $\rightarrow$ FastAPI Response $\rightarrow$ Flutter UI (State Update).
\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth,height=0.4\textheight,keepaspectratio]{DataFlowLevel1.png}
	  \caption{DFD Level 1: Core Processing}
	  \label{fig:dfd1}
	\end{figure}
\end{center}"""

content = content.replace(old_dfd1, new_dfd1)

# 4. Add Activity Diagram before State Transition
old_state_start = r"""\subsection{State Transition}"""

new_activity = r"""\subsection{Activity Diagram}
The activity diagram outlines the control flow of the underwriting process from application submission to the final premium calculation and closure.
\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth,height=0.45\textheight,keepaspectratio]{Activity.png}
	  \caption{Activity Diagram for Case Processing}
	  \label{fig:activity}
	\end{figure}
\end{center}

\subsection{State Transition}"""

content = content.replace(old_state_start, new_activity)

# 5. Update State Transition Size
old_state = r"""\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth]{StateTransistion.png}
	  \caption{State transition diagram of Case Stages}
	  \label{fig:state-dig}
	\end{figure}
\end{center}"""

new_state = r"""\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth,height=0.45\textheight,keepaspectratio]{StateTransistion.png}
	  \caption{State transition diagram of Case Stages}
	  \label{fig:state-dig}
	\end{figure}
\end{center}"""

content = content.replace(old_state, new_state)

# 6. Update Architecture Diagram Size
old_arch = r"""\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth]{Architecture.png}
	  \caption{System Architecture diagram}
	  \label{fig:arch-dig}
	\end{figure}
\end{center}"""

new_arch = r"""\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.95\textwidth,height=0.45\textheight,keepaspectratio]{Architecture.png}
	  \caption{System Architecture diagram}
	  \label{fig:arch-dig}
	\end{figure}
\end{center}"""

content = content.replace(old_arch, new_arch)

# 7. Update Class Diagram Size and append Sequence Diagram
old_class = r"""\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.85\textwidth]{ClassDiagram.png}
	  \caption{Class Diagram representing Database ORM Models}
	  \label{fig:class-dig}
	\end{figure}
\end{center}"""

new_class = r"""\begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.95\textwidth,height=0.45\textheight,keepaspectratio]{ClassDiagram.png}
	  \caption{Class Diagram representing Database ORM Models}
	  \label{fig:class-dig}
	\end{figure}
\end{center} 

\subsection{Sequence Diagram}
The sequence diagram illustrates the temporal interactions between the Underwriter, Frontend UI, FastAPI Backend, AI/ML Models, and External APIs.
 \begin{center}
	\begin{figure}[!htbp]
		\centering
		\includegraphics[width=0.95\textwidth,height=0.45\textheight,keepaspectratio]{Sequence.png}
	  \caption{Sequence Diagram of Core Underwriting Operations}
	  \label{fig:sequence-dig}
	\end{figure}
\end{center}"""

content = content.replace(old_class, new_class)


with open(filepath, 'w', encoding='utf-8') as f:
    f.write(content)
